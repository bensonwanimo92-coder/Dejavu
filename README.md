# Dejavu — Personal Property & Development Workspace

Dejavu is being rebuilt as an Android-first personal workspace for planning and managing land, house designs, agriculture, projects and the costs and timelines connected to them.

## Product areas

- **Home:** personal overview, shortcuts, projects, calendar, notes and expected output.
- **Projects:** house concepts, floor plans, rooms, materials, budgets and construction progress.
- **Plots:** land records, survey measurements, boundaries, soil, water, road access and lease timelines.
- **Agriculture:** planting plans, crops, farm requirements, harvest calendars and expected output.
- **Profile:** personal workspace settings and data preferences.

## Design direction

Warm cream surfaces, forest-green accents, botanical/architectural visual language, rounded cards, calm typography and a compact bottom navigation with a central quick-add action.

## Current implementation status

The rebuild is in progress on `rebuild/property-development-platform`. The first UI foundation replaces the old messaging home with the new dashboard and adds initial project, plot, house and planting-plan views.

Important: this first pass is a UI prototype. Sample values are illustrative and the add flows are not yet connected to durable Firestore records. Survey mapping, editable floor-plan drawing/3D, lease records, crop/requirement persistence, financial calculations and calendar sync still need implementation and testing.

## Build

The GitHub Actions workflow `.github/workflows/prototype-build.yml` generates the Android scaffold, restores the Flutter source files, runs `flutter analyze` and builds release APKs. Builds are not considered verified until the workflow succeeds and the APK is installed and tested on a real Android device.
