import Quickshell.Io

// One bounded HTTPS GET at a time: curl gives up after 10 seconds or 64 KiB, so nothing larger reaches the shell.
Process {
  id: fetch

  property var done

  // Calls callback(body); the body is empty or cut short if the request failed.
  function get(url, callback) {
    if (running) return
    done = callback
    command = ["curl", "-q", "-fsS", "--globoff", "--proto", "=https", "--connect-timeout", "5", "--max-time", "10", "--max-filesize", "65536", "--", url]
    running = true
  }

  stdout: StdioCollector { onStreamFinished: if (fetch.done) fetch.done(text) }
}
