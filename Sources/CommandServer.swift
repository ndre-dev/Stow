// Lets `stowctl` ask Stow to do things, through a socket in Stow's own folder.
// Only your user account can open it. It is there only while the command is
// installed, because whoever can use it can see the names of your files.

import Foundation

final class CommandServer: Sendable {
    typealias Handler = @MainActor @Sendable (Request, @escaping (Int, Int) -> Void) async -> Reply
    enum Start: Equatable { case on, taken, failed }

    private let path: String
    private let handle: Int32
    private let source: DispatchSourceRead

    // `taken` means that another copy of Stow already answers here.
    static func start(at url: URL, _ answer: @escaping Handler) -> (Start, CommandServer?) {
        switch Socket.connect(url.path) {
        case .success(let other):
            close(other)
            return (.taken, nil)
        case .failure(let error) where error.code == .ECONNREFUSED: unlink(url.path)       // left by a crash
        case .failure(let error) where error.code == .ENOENT: break
        case .failure: return (.failed, nil)
        }
        guard var address = Socket.address(url.path) else { return (.failed, nil) }
        let handle = Socket.make()
        guard handle >= 0 else { return (.failed, nil) }
        let old = umask(0o177)
        let bound = withUnsafePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(handle, $0, socklen_t(MemoryLayout<sockaddr_un>.size)) }
        }
        umask(old)
        guard bound == 0, listen(handle, 8) == 0 else {
            close(handle)
            return (.failed, nil)
        }
        return (.on, CommandServer(url.path, handle, answer))
    }

    private init(_ path: String, _ handle: Int32, _ answer: @escaping Handler) {
        self.path = path
        self.handle = handle
        source = DispatchSource.makeReadSource(fileDescriptor: handle, queue: DispatchQueue(label: "stow.command"))
        source.setEventHandler {
            let client = accept(handle, nil, nil)
            guard client >= 0 else { return }
            DispatchQueue.global(qos: .userInitiated).async { Self.serve(client, answer) }
        }
        source.setCancelHandler { close(handle) }
        source.resume()
    }

    func stop() {
        source.cancel()
        unlink(path)
    }

    private static func serve(_ client: Int32, _ answer: @escaping Handler) {
        Socket.prepare(client)
        var user = uid_t.max, group = gid_t.max
        guard getpeereid(client, &user, &group) == 0, user == getuid() else { close(client); return }
        var limit = timeval(tv_sec: 5, tv_usec: 0)
        for option in [SO_RCVTIMEO, SO_SNDTIMEO] {
            setsockopt(client, SOL_SOCKET, option, &limit, socklen_t(MemoryLayout<timeval>.size))
        }
        var request: Request?
        Socket.readLines(from: client, most: 1_048_576) { line in
            request = try? JSONDecoder().decode(Request.self, from: line)
            return false
        }
        // Writes wait their turn here, so that a slow reader never holds up the window.
        let queue = DispatchQueue(label: "stow.command.reply")
        guard let request else {
            queue.async {
                _ = Socket.write(Message.reply(Reply(error: "Stow could not read this request. If you have just updated Stow, quit it and open it again.")).line, to: client)
                close(client)
            }
            return
        }
        let id = UUID()
        Task { @MainActor in
            let work = Task { @MainActor in
                await answer(request) { done, total in
                    let line = Message.progress(done: done, total: total).line
                    queue.async { if !Socket.write(line, to: client) { gone(id) } }
                }
            }
            running[id] = work
            let reply = await work.value
            running[id] = nil
            queue.async {
                _ = Socket.write(Message.reply(reply).line, to: client)
                close(client)
            }
        }
    }

    // The command was stopped, so stop its work as well.
    @MainActor private static var running: [UUID: Task<Reply, Never>] = [:]
    private static func gone(_ id: UUID) {
        Task { @MainActor in running[id]?.cancel() }
    }
}
