{
  lib,
  flatpak,
  symlinkJoin,
  writeShellScriptBin,
  makeDesktopItem,
  appId,
  arch,
  branch,
  commit,
  remoteName,
  remoteUrl,
  version,
  ...
}:

let
  pname = "orion-browser";
  ref = "app/${appId}/${arch}/${branch}";

binScript = writeShellScriptBin pname ''
  export PATH="${lib.makeBinPath [ flatpak ]}:$PATH"
  export XDG_DATA_DIRS="$HOME/.local/share/flatpak/exports/share:/var/lib/flatpak/exports/share''${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"

  flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
  flatpak remote-add --user --if-not-exists ${remoteName} ${remoteUrl}

  if ! flatpak info --user ${appId} >/dev/null 2>&1; then
    echo "Installing Orion ${version} from ${remoteName}..."
    flatpak install --user --noninteractive --assumeyes ${remoteName} ${ref}
  fi

  current_commit="$(flatpak info --user --show-commit ${appId} 2>/dev/null || true)"

  if [ "$current_commit" != "${commit}" ]; then
    echo "Pinning Orion to ${version} (${commit})..."
    flatpak update --user --noninteractive --assumeyes --commit=${commit} ${ref}
  fi

  exec flatpak run --user ${appId} "$@"
'';

  desktopItem = makeDesktopItem {
    name = pname;
    desktopName = "Orion Browser";
    exec = "${binScript}/bin/${pname}";
    icon = appId;
    categories = [
      "Network"
      "WebBrowser"
    ];
  };
in
symlinkJoin {
  name = "${pname}-${version}";
  paths = [
    binScript
    desktopItem
  ];

  meta = {
    description = "Wrapper for the Orion Browser Flatpak";
    mainProgram = pname;
  };
}
