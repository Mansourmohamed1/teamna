# Local emulator demo data

The seed script refuses to run unless `GCLOUD_PROJECT` starts with `demo-` and both Auth and Firestore point to localhost. It creates the accounts `leader@teamna.test` and `member@teamna.test`, each with password `TeamnaDemo!123`, plus five projects, memberships, roles, applications, five task states, chat messages, and a meeting.

From the repository root, start only the local emulators in one terminal:

```powershell
firebase emulators:start --project demo-t2mna-local --only auth,firestore,storage
```

In a second terminal seed them:

```powershell
cd tools/seed_emulator
npm install
$env:GCLOUD_PROJECT = 'demo-t2mna-local'
$env:FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099'
$env:FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080'
npm run seed
```

Run Flutter against the same demo project:

```powershell
cd ../..
flutter run -d emulator-5554 --dart-define=USE_FIREBASE_EMULATORS=true --dart-define=FIREBASE_EMULATOR_PROJECT_ID=demo-t2mna-local
```

Android emulators use `10.0.2.2` automatically. For a physical phone, set `FIREBASE_EMULATOR_HOST` to the development computer's LAN IP, for example `--dart-define=FIREBASE_EMULATOR_HOST=192.168.1.20`, and allow the emulator ports through the local firewall. Never point Flutter or the seed script at the production project when using this data.
