{ pkgs, ... }:
# Kanban (community id: obsidian-kanban) -- markdown-backed kanban boards.
# https://community.obsidian.md/plugins/obsidian-kanban
#
# Upstream was mgmeyers/obsidian-kanban and now lives in the Obsidian Community
# Archive org, so the URLs below use the canonical redirect target:
#   https://github.com/community-archive/obsidian-kanban
#
# NOTE: 2.0.51 is the last release (2024-05-31) -- effectively unmaintained, but
# still listed in the community catalogue. These assets predate GitHub's release
# digests, so the hashes below came from `nix-prefetch-url` rather than the API.
#
# To bump: change `version`, set every hash to lib.fakeSha256, then read the
# `wanted: sha256-...` values from a failing `nix build` of this file.
let
  version = "2.0.51";
in
(pkgs.callPackage ./mkObsidianPlugin.nix { }) {
  pname = "obsidian-kanban";
  pluginId = "obsidian-kanban";
  owner = "community-archive";
  repo = "obsidian-kanban";
  inherit version;
  description = "Kanban: create markdown-backed Kanban boards in Obsidian";
  homepage = "https://github.com/community-archive/obsidian-kanban";
  license = pkgs.lib.licenses.gpl3Only;
  assets = {
    "main.js" = "sha256-p+O9TPJfm39TqEHETOmQ2w7195VOvKsXrm3KgDEMOaw=";
    "manifest.json" = "sha256-JJdnhwl+rUZ5aeAUo1ZU56gOTbSal3aJpIr636FeGFQ=";
    "styles.css" = "sha256-7PbdMfFyfEQczm9UeUsNORbc//yH+he4VceboEqF2ac=";
  };
}
