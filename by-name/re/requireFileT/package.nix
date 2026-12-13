{ pkgs, requireFile }:
{
  url,
  hash,
  name ?
    if (builtins.match ".*xt=urn:bt[im]h:([^&]{64}|[^&]{40}).*" url) == null then
      "bittorrent"
    else
      "bittorrent-" + builtins.head (builtins.match ".*xt=urn:bt[im]h:([^&]{64}|[^&]{40}).*" url),
  message ? null,
  ...
}@args:
if hash == "" then
  pkgs.runCommand name { } ''
    echo "This package requires a large file that cannot be fetched automatically." >&2
    echo "Please download it (magnet: ${url}) and add it to the Nix store," >&2
    echo "or override the package's requireFileT argument to fetch it automatically" >&2
    echo "(e.g. use fetch.<package> to download via torrent)." >&2
    exit 1
  ''
else
  requireFile {
    inherit name;
    hash = hash;
    url = url;
    message =
      if message != null then
        message
      else
        ''
          This package requires a large file that cannot be fetched automatically.
          Please download it (magnet: ${url}) and add it to the Nix store:

            nix-store --add-fixed sha256 <file>

          Or override the package's requireFileT argument to fetch it automatically.
        '';
  }
