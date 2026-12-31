# claude-code

Claude Code CLI, rebuilt from the JavaScript bundle in the npm package.

Anthropic does not publish the CLI source. Releases up to `2.1.112` ship the
built JavaScript (`cli.js`) in the npm tarball, which `bun build --compile`
turns into a native executable here. Release `2.1.113` and later contain only
a precompiled Bun AOT binary (machine code, no JavaScript), so they cannot be
compiled from source. The update script picks the newest npm release that still
ships `cli.js`.
