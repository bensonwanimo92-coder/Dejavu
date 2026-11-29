# De~javu roadmap

## Foundation
- [x] Flutter source skeleton and theme
- [x] Firebase auth integration source
- [x] Firestore chat screens and data flow source
- [ ] Android Gradle scaffolding verified
- [ ] Build and install on Android device

## Identity and safety
- [ ] Profile creation and validation
- [ ] Server-enforced unique usernames
- [ ] Private profile and discovery controls
- [ ] Block/report tools
- [ ] Rules emulator test suite
- [ ] App Check and abuse limits

## Messaging reliability
- [ ] Local database and outgoing queue
- [ ] Offline sync, retry, deduplication
- [ ] Pagination and retention controls
- [ ] Delivered/read receipts and typing indicators
- [ ] Push notifications

## Media, groups and calls
- [ ] Groups and admin controls
- [ ] Media compression, storage and download preferences
- [ ] Voice notes
- [ ] Audio/video calling (WebRTC)

## Privacy and release
- [ ] Audited E2EE library/protocol and key lifecycle
- [ ] Privacy controls and disappearing messages
- [ ] Performance, accessibility and low-end Android QA
- [ ] Play Store compliance, release build and signing

## Milestone 0.9 — profile and identity backend scaffolding
Client profile service and trusted callable username reserve/search functions added; security rules tightened. Still requires server deployment, App Check enforcement, rule/callable tests and threat-model review.
