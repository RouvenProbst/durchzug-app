# App Review Response - Guideline 2.1

App: DurchZug
Version reviewed: 0.8.0
Build: 10
Platform: iPhone / iOS
App Store Connect app ID: 6850246504

## Reply to App Review

Hello App Review Team,

Thank you for your review. Please find the requested information below.

### 1. Screen recording

The requested screen recording is attached separately. It was captured on a physical iPhone running the latest available iOS version, starts with launching the app, and demonstrates the typical first-use flow:

1. Launch DurchZug.
2. Open "Rauchfrei-Start wählen" and enter a start date and the former tobacco or nicotine product.
3. Optionally enter daily consumption and purchase costs.
4. View the overview, streak, estimated savings, and level progress.
5. Create an aid under "Hilfsmittel".
6. Create a situation under "Situationen" and record a completed situation with the confirmation screen.
7. Create a personal situation reward and view its requirements.
8. Open "Mein Körper" and review the product-specific health timeline and references.
9. Open Configuration, show the optional local notification setting, and demonstrate that local personal data can be deleted under Privacy.

The app does not include account creation, login, account deletion, user-generated content shared with other users, or in-app purchases. Accordingly, no corresponding flows are present.

### 2. Purpose and target audience

DurchZug is a private, local-only iPhone app for adults who want to stop using cigarettes, tobacco sticks, or e-cigarettes. It helps users organize everyday risk situations, track completed moments, understand time-based body and withdrawal milestones, estimate avoided spending, and define personal rewards.

The problem it solves is making a smoke-free journey more visible and manageable without requiring an account or sending personal entries to a server. The main value is a simple personal log that combines situations, aids, progress, body milestones, and rewards in one place.

The app is positioned as a personal journal and does not provide diagnosis, medical treatment, or an individualized medical prognosis.

### 3. Setup and access to main features

No login, account, credentials, activation code, sample file, or network connection is required for the core functionality.

Setup:

1. Launch the app and tap "Rauchfrei-Start wählen" on the overview.
2. Select a start date that is not in the future.
3. Select the former product: manufactured cigarettes, rolled cigarettes, tobacco sticks, or e-cigarettes.
4. Enter daily consumption. Purchase quantity and price are optional and are only needed for the savings estimate.
5. Save the start.

Main features:

- Overview: view smoke-free time, estimated savings when cost data was entered, streak visualization, progress, and level.
- Situationen: create a situation and optionally define a repetition target; confirm a completed moment using the checkmark and optionally choose an aid.
- Hilfsmittel: create personal aids such as water, a short walk, breathing, or a call and view how often an aid was used.
- Belohnungen: create personal rewards with one or more stored-difficulty requirements. Only successful situations recorded after a reward was saved count toward that reward. Reaching the requirement enables a confirmation step before redemption.
- Mein Körper: view time-based product-specific milestones. These are elapsed-time references, not physical measurements or individualized health predictions.
- Konfiguration: edit consumption, manage optional local milestone notifications, restart the journey, or open Privacy.
- Privacy: delete all local entries directly inside the app.

### 4. External services, tools, and platforms

The app does not use a backend server, cloud database, analytics service, advertising network, authentication provider, payment processor, AI service, or third-party SDK for its core functionality.

It uses Apple system frameworks and features, including SwiftUI, Foundation, the local iOS file system with file protection, and UserNotifications for optional local reminder notifications.

The health timeline includes links to public reference material from WHO, the US Surgeon General, National Cancer Institute, CDC, NHS, American Cancer Society, and cited publications. These links open in an external browser only when the user selects them. The app does not transmit the user's local diary entries to these sites.

Support and privacy pages are hosted as static GitHub Pages websites:

- Support: https://rouvenprobst.github.io/durchzug-app/support/
- Privacy: https://rouvenprobst.github.io/durchzug-app/privacy/

### 5. Regional differences

The submitted app is distributed in Germany and uses German as its primary language. The described functionality is consistent within the selected region. There are no region-specific accounts, content feeds, prices, entitlements, or paid features. The health timeline content is selected only by the former product type entered by the user, not by geographic region.

### 6. Regulated industry or protected third-party material

DurchZug is declared not to be a regulated medical product. It does not diagnose, prevent, monitor, or treat a disease or physiological condition and does not replace professional medical advice. It records user-entered progress and displays general, source-linked elapsed-time references about smoking or nicotine cessation.

The visual interface and explanatory texts were created for DurchZug. Apple SF Symbols and system UI components are used under their applicable Apple platform terms. External medical and scientific sources are linked by URL and are credited in the app; their full content is not embedded as protected third-party media. No licensed third-party images, video, audio, or streaming content are required for core functionality.

### 7. In-App Purchase

The app does not implement In-App Purchase and has no paid content, subscriptions, consumables, or premium features. There is nothing to purchase inside the app.

The app was tested on physical iPhone hardware and across supported simulator device sizes, including compact and large iPhone layouts, Dynamic Type, iPad compatibility, and the typical local workflows. The requested physical-device recording is attached separately with this response.

Best regards,
Rouven Probst
