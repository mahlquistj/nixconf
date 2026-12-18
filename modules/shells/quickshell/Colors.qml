pragma Singleton

// Colors: the shell-wide Matugen palette singleton.
//
// The pragma above must stay on the first line: comment lines that
// contain code examples with braces before it silently disable the
// pragma, and the type then loads with every property reading
// undefined — no error anywhere in the log (Qt 6.12 / quickshell
// 0.3.2). Keep this header prose-only.
//
// Usage from any widget (after `import qs`): bind role properties
// like Colors.surface_container, Colors.on_surface, Colors.outline.
//
// The FileView watches ~/.config/quickshell/colors.json (written by
// the matugen template registered below on every apply-colors run)
// and reloads it when the wallpaper changes; every binding that
// reads a role updates live, no restart.

import Quickshell
import Quickshell.Io

Singleton {
  id: root

  // False until colors.json exists (i.e. before the first
  // apply-colors run); the aliases below then serve the defaults.
  readonly property bool loaded: colorsFile.loaded

  FileView {
    id: colorsFile

    path: Quickshell.shellDir + "/colors.json"

    watchChanges: true
    onFileChanged: this.reload()

    // Every default is a fallback, not just decoration: a missing or
    // incomplete file leaves the property untouched, so the shell
    // renders (ugly but alive) even before matugen has run.
    JsonAdapter {
      id: palette

      property string primary: "#89b4fa"
      property string on_primary: "#11111b"
      property string primary_container: "#2d3a5c"
      property string on_primary_container: "#d3e0ff"
      property string secondary: "#7f849c"
      property string on_secondary: "#11111b"
      property string secondary_container: "#3b3f51"
      property string on_secondary_container: "#dde1f5"
      property string tertiary: "#b4befe"
      property string on_tertiary: "#11111b"
      property string tertiary_container: "#43436b"
      property string on_tertiary_container: "#e6e6ff"
      property string error: "#f38ba8"
      property string on_error: "#11111b"
      property string error_container: "#5c2b38"
      property string on_error_container: "#ffd9e0"
      property string surface: "#1e1e2e"
      property string on_surface: "#cdd6f4"
      property string surface_variant: "#45475a"
      property string on_surface_variant: "#a6adc8"
      property string surface_dim: "#12121c"
      property string surface_bright: "#393947"
      property string surface_tint: "#89b4fa"
      property string surface_container_lowest: "#11111b"
      property string surface_container_low: "#1b1b28"
      property string surface_container: "#1f1f2d"
      property string surface_container_high: "#292937"
      property string surface_container_highest: "#333341"
      property string inverse_surface: "#cdd6f4"
      property string inverse_on_surface: "#1e1e2e"
      property string inverse_primary: "#4a5578"
      property string outline: "#9399b2"
      property string outline_variant: "#585b70"
      property string shadow: "#11111b"
      property string scrim: "#11111b"
      property string primary_fixed: "#2d3a5c"
      property string primary_fixed_dim: "#27324f"
      property string on_primary_fixed: "#11111b"
      property string on_primary_fixed_variant: "#d3e0ff"
      property string secondary_fixed: "#3b3f51"
      property string secondary_fixed_dim: "#333747"
      property string on_secondary_fixed: "#11111b"
      property string on_secondary_fixed_variant: "#dde1f5"
      property string tertiary_fixed: "#43436b"
      property string tertiary_fixed_dim: "#3a3a5d"
      property string on_tertiary_fixed: "#11111b"
      property string on_tertiary_fixed_variant: "#e6e6ff"
      // Not built-in M3 roles: matugen derives these from
      // theme.matugen.customColors.success / .warning (defaulted by this
      // flake's quickshell module). An older colors.json simply lacks the
      // keys and keeps these fallbacks.
      property string success: "#a6e3a1"
      property string on_success: "#12380b"
      property string success_container: "#265022"
      property string on_success_container: "#bff0b1"
      property string warning: "#f9e2af"
      property string on_warning: "#3a2d00"
      property string warning_container: "#564200"
      property string on_warning_container: "#fede9f"
    }
  }

  // Role aliases. `palette` is a JsonAdapter, so these are reactive:
  // reload -> properties change -> every consumer binding re-runs.
  property alias primary: palette.primary
  property alias on_primary: palette.on_primary
  property alias primary_container: palette.primary_container
  property alias on_primary_container: palette.on_primary_container
  property alias secondary: palette.secondary
  property alias on_secondary: palette.on_secondary
  property alias secondary_container: palette.secondary_container
  property alias on_secondary_container: palette.on_secondary_container
  property alias tertiary: palette.tertiary
  property alias on_tertiary: palette.on_tertiary
  property alias tertiary_container: palette.tertiary_container
  property alias on_tertiary_container: palette.on_tertiary_container
  property alias error: palette.error
  property alias on_error: palette.on_error
  property alias error_container: palette.error_container
  property alias on_error_container: palette.on_error_container
  property alias surface: palette.surface
  property alias on_surface: palette.on_surface
  property alias surface_variant: palette.surface_variant
  property alias on_surface_variant: palette.on_surface_variant
  property alias surface_dim: palette.surface_dim
  property alias surface_bright: palette.surface_bright
  property alias surface_tint: palette.surface_tint
  property alias surface_container_lowest: palette.surface_container_lowest
  property alias surface_container_low: palette.surface_container_low
  property alias surface_container: palette.surface_container
  property alias surface_container_high: palette.surface_container_high
  property alias surface_container_highest: palette.surface_container_highest
  property alias inverse_surface: palette.inverse_surface
  property alias inverse_on_surface: palette.inverse_on_surface
  property alias inverse_primary: palette.inverse_primary
  property alias outline: palette.outline
  property alias outline_variant: palette.outline_variant
  property alias shadow: palette.shadow
  property alias scrim: palette.scrim
  property alias primary_fixed: palette.primary_fixed
  property alias primary_fixed_dim: palette.primary_fixed_dim
  property alias on_primary_fixed: palette.on_primary_fixed
  property alias on_primary_fixed_variant: palette.on_primary_fixed_variant
  property alias secondary_fixed: palette.secondary_fixed
  property alias secondary_fixed_dim: palette.secondary_fixed_dim
  property alias on_secondary_fixed: palette.on_secondary_fixed
  property alias on_secondary_fixed_variant: palette.on_secondary_fixed_variant
  property alias tertiary_fixed: palette.tertiary_fixed
  property alias tertiary_fixed_dim: palette.tertiary_fixed_dim
  property alias on_tertiary_fixed: palette.on_tertiary_fixed
  property alias on_tertiary_fixed_variant: palette.on_tertiary_fixed_variant
  property alias success: palette.success
  property alias on_success: palette.on_success
  property alias success_container: palette.success_container
  property alias on_success_container: palette.on_success_container
  property alias warning: palette.warning
  property alias on_warning: palette.on_warning
  property alias warning_container: palette.warning_container
  property alias on_warning_container: palette.on_warning_container
}
