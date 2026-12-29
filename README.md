# Dejavu — Personal Future Planning Workspace

Dejavu is being rebuilt as an Android-first personal workspace for planning and managing land, house designs, agriculture, projects, goals and the costs and timelines connected to them.

## Product areas

- **Home:** personal overview, shortcuts, saved plans and project progress.
- **Projects:** house concepts, floor plans, rooms, materials, budgets and construction progress.
- **Plots:** land records, survey measurements, boundaries, soil, water, road access and lease timelines.
- **Agriculture:** planting plans, crops, farm requirements, harvest calendars and expected output.
- **Profile:** personal workspace settings and data preferences.

## Design direction

Warm cream surfaces, forest-green accents, botanical and architectural visual language, rounded cards, calm typography and compact bottom navigation with a central quick-add action.

## Rebuild progress

- First dashboard and initial project, plot, house and planting views implemented.
- Release APK pipeline passed in GitHub Actions.
- Owner-scoped Firestore planning service added for creating, listing, progressing and deleting personal plans.
- Firestore rules added for the `users/{uid}/futurePlans` subcollection.
- Dashboard project preview and Projects page now read saved plans from Firestore.
- Quick-add project, plot and reminder flows now save plan records to Firestore.

## Important limitations in this milestone

This is an incremental foundation, not the finished product. Detailed plot mapping and GPS survey, editable floor-plan drawing and 3D, crop-specific data and harvest calculations, cost estimation, reminders, calendar integration, attachments, offline sync and backup are still to be built and tested. Existing illustrative screen content must not be treated as real measurements or financial advice.

## Android build

The workflow `.github/workflows/prototype-build.yml` generates the Android scaffold, restores Flutter source, runs `flutter analyze`, builds release APKs split by ABI, and uploads the APK artifacts.

## Firebase rules deployment

The workflow `.github/workflows/firebase-deploy.yml` can manually deploy Firestore rules and indexes from `rebuild/property-development-platform`. It requires the repository secret `FIREBASE_SERVICE_ACCOUNT`. Review the rules and branch before running the deployment.
