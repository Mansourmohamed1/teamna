<div align="center">

<img src="assets/readme/banner.png" alt="T2MNA – Achieve Together" width="100%"/>

<br/>

# T2MNA

**Find teammates · Build real teams · Ship together**

A Flutter app for developers from DEPI, NTI, ITI and universities to find each other, form project teams, and deliver work in one shared workspace.

<br/>

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)
![Cubit](https://img.shields.io/badge/State-Cubit-5B3AA8?style=for-the-badge)
![Clean Architecture](https://img.shields.io/badge/Clean-Architecture-FF8A24?style=for-the-badge)
![Light & Dark](https://img.shields.io/badge/Theme-Light%20%26%20Dark-2D1B55?style=for-the-badge)

[Screenshots](#-screenshots) · [Features](#-features) · [Architecture](#-architecture) · [Tech Stack](#-tech-stack) · [Getting Started](#-getting-started)

</div>

---

## 📱 Screenshots

<div align="center">
  <img src="assets/readme/screens-showcase.png" alt="T2MNA screens" width="100%"/>
</div>

<br/>

<table align="center">
  <tr>
    <td align="center"><img src="assets/readme/home.png" width="230" alt="Home"/></td>
    <td align="center"><img src="assets/readme/workspace.png" width="230" alt="Workspace"/></td>
    <td align="center"><img src="assets/readme/project-overview.png" width="230" alt="Project Overview"/></td>
  </tr>
  <tr>
    <td align="center"><b>Home</b><br/><sub>Application pipeline & status cards</sub></td>
    <td align="center"><b>Workspace</b><br/><sub>Leading / Member projects with progress</sub></td>
    <td align="center"><b>Project Overview</b><br/><sub>Tabs, progress ring & health check</sub></td>
  </tr>
</table>

---

## 💡 Why T2MNA?

> Finding teammates usually happens in scattered chat groups. Applicants don't know where their applications stand, and once a team forms, the work moves to separate tools.

**T2MNA puts the whole path in one app:**

```
Verified profile  →  Skill-matched discovery  →  Guarded application  →  Shared workspace  →  Reviewed tasks  →  Structured handoff
```

| 👑 Project Leaders | 🧑‍💻 Contributors |
|---|---|
| Publish projects with roles, stack and commitment | Discover projects ranked by skill match |
| Accept applicants into open seats | Apply with a pitch, availability and links |
| Assign tasks and review submissions | Deliver tasks and submit them for review |

---

## ✨ Features

<details open>
<summary><b>🔐 Authentication & Onboarding</b></summary>

<br/>

- Email & password sign-up and sign-in
- Google Sign-In
- Email verification with resend
- Password reset by email
- 3-screen onboarding: *Find Your People · Build Real Teams · From Ideas to Impact*
- Smart splash routing based on session, email verification and profile status

</details>

<details open>
<summary><b>🪪 Profile Wizard & Verification</b></summary>

<br/>

- **Autofill from CV**: upload a PDF and the app fills your initiative, track, round, status, skills and GitHub link
- Or fill it in manually, step by step
- Draft saved on the device, so you can finish later
- Upload proof of enrollment to request the **Verified badge**

</details>

<details open>
<summary><b>🏠 Home</b></summary>

<br/>

- Personal header with a notification bell and unread badge
- Campaign carousel: *Dream Together · Build Together · Achieve Together*
- **My Applications**: Total / Pending / Accepted / Rejected
- Continue Your Journey · Featured Opportunities · People You Should Meet · Drafts

</details>

<details open>
<summary><b>🧭 Explore</b></summary>

<br/>

- Search projects, domains, skills and stacks
- Filters: domain, open positions, skills, weekly commitment, availability, stage
- Sort by most relevant, latest or most open seats
- **Skill match %** on every project
- Apply with a role, pitch, weekly availability and portfolio links
- Built-in checks block self-applications, closed projects and duplicate applications

</details>

<details open>
<summary><b>🚀 Create a Project</b></summary>

<br/>

Five steps: **Problem → Stack → Roles → Commitment → Publish**

- Domains: EdTech, Health, Transport, E-commerce, Social, FinTech
- Roles with seat counters: Flutter, Back-End, UI/UX, QA
- Weekly hours, duration and exit-handoff rule
- Cover image upload (JPG, PNG, WebP, up to 5 MB)
- Save as draft or publish instantly

</details>

<details open>
<summary><b>🗂️ Workspace & Leader Tools</b></summary>

<br/>

- All / Leading / Member filters with live counts
- Project tabs: **Overview · Applications · Team · Tasks · Handoffs**
- Progress ring with overdue, blocked and due-soon alerts
- Accept or reject applicants in a single atomic transaction
- Roles: Leader, Co-leader (with permissions), Member
- Transfer leadership, project settings and danger zone

</details>

<details open>
<summary><b>✅ Tasks & Reviews</b></summary>

<br/>

- Board: **To Do · In Progress · In Review · Blocked · Done**
- Types (Task, Bug, Feature, Subtask) and priorities (Low → Urgent)
- Assignees, comments, attachments and an activity log
- Submit work for review → **Approve** or **Request changes**
- No self-review

</details>

<details open>
<summary><b>🤝 Handoffs</b></summary>

<br/>

- Responsibility transfer and leave-project requests
- Leave requests include the branch URL, completed tasks and blocker notes
- Leaders must transfer leadership before leaving

</details>

<details open>
<summary><b>🔔 Notifications</b></summary>

<br/>

- 20 event types across applications, team, tasks, handoffs and projects
- Push notifications via Firebase Cloud Messaging
- Tap a notification to jump to the right screen
- Notification center: All · Unread · Projects · Tasks · Team

</details>

<details open>
<summary><b>👤 Profile & Settings</b></summary>

<br/>

- Stats, verification, skills, links, availability, projects and activity timeline
- Privacy toggles for links and statistics
- **Light / Dark / System** theme

</details>

---

## 🔄 User Journey

```mermaid
flowchart LR
    A([Splash]) --> B[Onboarding]
    B --> C[Sign up / Sign in]
    C --> D[Verify email]
    D --> E[Profile wizard]
    E --> F[Home]
    F --> G[Explore & apply]
    G --> H{Leader review}
    H -- Accepted --> I[Workspace]
    H -- Rejected --> F
    I --> J[Tasks & reviews]
    J --> K([Handoff])
```

---

## 🏗️ Architecture

Clean Architecture, organized **feature by feature**.

```mermaid
flowchart TB
    subgraph P[Presentation]
        UI[Screens & Widgets] --> CU[Cubits]
    end
    subgraph D[Domain]
        UC[Use Cases] --> RC[Repository Contracts]
    end
    subgraph DA[Data]
        RI[Repositories] --> DS[Data Sources]
    end
    CU --> UC
    RC -.-> RI
    DS --> FB[(Firebase)]
    DS --> CL[(Cloudinary)]
    DS --> SP[(Local Cache)]
```

<details>
<summary><b>📁 Project structure</b></summary>

<br/>

```
lib/
├── core/
│   ├── cache/  constants/  di/  Errors/  routes/
│   ├── services/  shared/  theme/  utils/  validators/
├── features/
│   ├── auth/              ├── home/                 ├── task_management/
│   ├── splash/            ├── Explore/              ├── notifications/
│   ├── onboarding/        ├── create_team/          ├── profile/
│   ├── profile_wizard/    ├── project_workspace/    ├── settings/
│   ├── main/              ├── leader_workspace/     └── developer_workspace/
├── main.dart
└── teamna_app.dart
```

Each feature has its own `data/`, `domain/` and `presentation/` layers.

</details>

<details>
<summary><b>🗄️ Firestore structure</b></summary>

<br/>

```
users/{uid}
├── notifications/{eventId}
└── fcmTokens/{token}

projects/{projectId}
├── members/{uid}
├── requiredRoles/{roleId}
├── tasks/{taskId}
│   ├── comments/
│   ├── activity/
│   └── submissions/
├── handoffs/{handoffId}
└── attachments/{attachmentId}

applications/{applicationId}
```

</details>

---

## 🧰 Tech Stack

| Layer | Tools |
|---|---|
| **UI** | Flutter · flutter_screenutil · flutter_svg · cached_network_image |
| **State & DI** | flutter_bloc (Cubit) · get_it · injectable · dartz · equatable |
| **Backend** | Firebase Auth · Cloud Firestore · Firebase Storage · Google Sign-In · Cloudinary |
| **Notifications** | Firebase Messaging · flutter_local_notifications |
| **Files** | file_picker · image_picker · syncfusion_flutter_pdf · open_filex |
| **Motion** | lottie · flutter_animate · skeletonizer · toastification |

---

## 🎨 Design System

| | Light | Dark |
|---|:---:|:---:|
| Primary | ![](https://img.shields.io/badge/-%235B3AA8-5B3AA8?style=flat-square) | ![](https://img.shields.io/badge/-%23A98AE8-A98AE8?style=flat-square) |
| Background | ![](https://img.shields.io/badge/-%23FBF0E6-FBF0E6?style=flat-square) | ![](https://img.shields.io/badge/-%23171321-171321?style=flat-square) |
| Surface | ![](https://img.shields.io/badge/-%23FFFFFF-FFFFFF?style=flat-square) | ![](https://img.shields.io/badge/-%23211B30-211B30?style=flat-square) |
| Text | ![](https://img.shields.io/badge/-%232D1B55-2D1B55?style=flat-square) | ![](https://img.shields.io/badge/-%23F5F0FF-F5F0FF?style=flat-square) |
| Accent | ![](https://img.shields.io/badge/-%23FF8A24-FF8A24?style=flat-square) | ![](https://img.shields.io/badge/-%23FF8A24-FF8A24?style=flat-square) |

**Fonts:** Poppins · Montserrat

---

## 🚀 Getting Started

```bash
# Clone
git clone <your-repo-url>
cd t2mna

# Install packages
flutter pub get

# Generate dependency injection code
dart run build_runner build --delete-conflicting-outputs

# Connect your Firebase project
flutterfire configure

# Run
flutter run
```

> **Requirements:** Flutter (stable) · a Firebase project with Auth (Email + Google), Firestore, Storage and Cloud Messaging · a Cloudinary unsigned upload preset (set it in `lib/core/services/upload/cloudinary_upload_service.dart`).

---

## 🗺️ Roadmap

- [ ] Server-side push sender (Cloud Functions) for users with the app closed
- [ ] Admin console for verification review
- [ ] Arabic localization and saved notification preferences
- [ ] Unit tests for transactions and the task review flow

---

<div align="center">

**T2MNA · Achieve Together** 💜

</div>
