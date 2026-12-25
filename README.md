# Hide 2.1 — Android (`app 2`)

`app 2` হলো **Hide** Android অ্যাপের নতুন সংস্করণ — `app 01`-এর Kotlin + Jetpack Compose ভিত্তির উপর তৈরি, map reliability fix, ping sweep timer এবং আরও পরিষ্কার UI polish সহ। মূল `SectorZeroApp` এবং ওয়েব অ্যাপ `Hide` অপরিবর্তিত রাখা হয়েছে।

## এই সংস্করণে কী নতুন / কী ঠিক করা হয়েছে

- **নিজের লোকেশন এখন সবসময় ম্যাপে দেখা যায়** — Normal এবং Impostor দুই ভূমিতেই। ম্যাপে আপনার live marker এখন একদম উপরে (সবচেয়ে top layer-এ) আঁকা হয়। একটি নির্দিষ্ট অবস্থান-চিহ্ন (dot) এবং বড়, স্পষ্ট `You · Normal` / `You · Impostor` লেবেল থাকে।
- **Marker sizing bug fix** — আগে custom `BitmapDrawable` marker ভিন্ন ভিন্ন ফোনের screen density-তে ভুল আকারে রেন্ডার হতে পারত (অনেক বড় হয়ে marker স্ক্রিনের বাইরে চলে যেত)। এখন bitmap-এর density ঠিকভাবে সেট করা এবং cache key-তে screen density রাখা হয়েছে।
- **GPS ফাঁক থাকলেও marker হারায় না** — কোনো কারণে কয়েক মুহূর্তের জন্য নতুন GPS fix না এলে সর্বশেষ বৈধ লোকেশনটিই ম্যাপে ধরে রাখা হয়।
- **Auto-follow + centre controls** — ম্যাপ প্রথমে আপনার live marker-এ centre ও zoom করে এবং আপনি না সরানো পর্যন্ত follow করে। ম্যাপ drag করলে auto-follow থামে (তখন নিজে ঘুরে দেখতে পারবেন); সবুজ/লাল crosshair বাটনে চাপলে আবার নিজের কাছে ফিরে আসে ও highlight হয়। দ্বিতীয় বাটনটি পুরো playing area-র centre-এ নিয়ে যায়।
- **ধারাবাহিক sweep timer** — Normal ও Impostor ম্যাপের উপরে compact **TARGET SWEEP / IMPOSTOR PING** কার্ডে পরবর্তী sweep-এর countdown ও progress bar দেখা যায়। Play ট্যাবের **Ping intel** কার্ডেও একই timer, শেষ refresh-এর সময় এবং active target-এর তালিকা থাকে।
- **Impostor-এর ম্যাপে সব active Normal Player-এর ping একসাথে** — নির্বাচিত sweep interval পূরণ হলেই সার্ভার সব active Normal Player-এর approximate ping একসাথে পাঠায়; ম্যাপে সবগুলো target marker ও তাদের dashed accuracy ring একই সময়ে দেখা যায় (২ জন active Normal Player দিয়ে যাচাই করা হয়েছে)। ম্যাপের উপরে `2 active targets pinned` লেখা আসে এবং Ping intel-এ সব নামের তালিকা থাকে।
- **Normal Player-এর ম্যাপ** — নিজের live marker এবং সব active Normal teammate-এর live marker একসাথে দেখা যায়। Impostor-এর approximate ping এলে সেটিও আলাদা লাল রঙে ও dashed ring-সহ দেখা যায়।
- **নতুন sweep tick fix** — আগে round-এ time limit না থাকলে প্রতি সেকেন্ডের timer চলত না; ফলে boundary grace countdown ও ping countdown স্থির থাকত। এখন timer সবসময় চলে, ফলে countdown ও boundary alert নির্ভরযোগ্য।
- **LocationTracker bug fix** — user system settings থেকে precise location চালু করার পর provider set বদলালে tracker আর আগের তালিকাতেই আটকে থাকত না; এখন provider বদলালে location update পুনরায় subscribe করে।
- **Manual location update উন্নত** — “Update Live Location Now” চাপলে এখন সর্বোচ্চ ৩.৫ সেকেন্ড পর্যন্ত নতুন fix-এর অপেক্ষা করে; indoors-এও spinner আটকে থাকে না।
- **Reconnect উন্নত** — server close handshake শুরু করলে (`onClosing`) এখন সঙ্গে সঙ্গে reconnect শুরু হয়, `onClosed`-এর জন্য অপেক্ষা করতে হয় না।
- **ম্যাপের চেহারা** — Barlow ফন্টে marker লেবেল, নিজের live marker-এর চারপাশে halo, বর্ধিত স্পষ্ট border, dark themed marker info window (নাম, ধরন, accuracy, সময়), DPI-scaled map tiles, এবং OpenStreetMap attribution যোগ করা হয়েছে।
- **Splash animation** — প্রারম্ভিক radar logo-তে ঘূর্ণায়মান sweep arc যোগ করা হয়েছে।
- **ভাষা ও নির্দেশনা** — Role reveal, lobby, join hint ও Settings-এর লেখা এখন নতুন “সব active target একসাথে” আচরণের সঙ্গে মিলিয়ে আপডেট করা হয়েছে।

## ম্যাপে কে কী দেখবে

| কে দেখছে | নিজের live marker | অন্যের কী দেখা যায় | কখন |
|---|---|---|---|
| **Normal Player** | সবুজ `You · Normal` + accuracy ring + pin | সব active Normal teammate-এর live সবুজ marker | ম্যাচ চলাকালীন সবসময় |
| **Normal Player** | উপরের মতোই | Impostor-এর approximate লাল ping + dashed ring | নির্বাচিত Normal ping interval পূরণ হলে |
| **Impostor** | লাল `You · Impostor` + accuracy ring + pin | সব active Normal Player-এর approximate amber target ping + dashed ring | ম্যাচ শুরুর পর প্রথম sweep এবং এরপর প্রতি নির্বাচিত Impostor sweep interval-এ, সবগুলো একসাথে |

### গুরুত্বপূর্ণ সীমাবদ্ধতা (backend privacy)

সার্ভারের বর্তমান ডিজাইন অনুযায়ী **Impostor কখনোই Normal Player-এর নিখুঁত live location পায় না** — সে পায় শুধু approximate scheduled **target pings** (কাছাকাছি coordinate ও ১২–৩০ মিটারের একটি approximate radius)। এই অ্যাপ সেই নিরাপদ আচরণই বজায় রাখে এবং timer শেষে **সব active Normal Player-এর approximate অবস্থান একসাথে ম্যাপে** দেখায়। যদি ভবিষ্যতে চাওয়া হয় যে timer শেষে Impostor **হুবহু live location** দেখবে, তবে সেটি Android অ্যাপের একা পরিবর্তন নয় — সার্ভারের privacy/location protocol বদলাতে হবে।

## অপরিবর্তিত gameplay ও কনফিগারেশন

- Package / applicationId: `com.sectorzero.app`, launcher label: **Hide**
- Version: `2.1.0` (`versionCode 3`)
- Backend: `https://sector-zero-zeta.vercel.app`, WebSocket path: `/ws`
- Normal / Impostor ভূমিকা, host settings, boundary (circle/polygon), capture radius/accuracy/confirm readings, boundary grace, disconnect grace, round time limit, শুধু Normal-দের জন্য চ্যাট এবং reconnect আচরণ আগের মতোই।
- Normal Players এখনো শুধু Normal teammate ও নিজের live location দেখে; Impostor এখনো Normal-দের live location পায় না।

## Build ও ইনস্টল

PowerShell-এ `app 2` ফোল্ডার থেকে:

```powershell
.\build-debug.ps1            # শুধু build করবে
.\build-debug.ps1 -Install   # build করে সংযুক্ত ফোনে install করবে
```

- Gradle JDK: `org.gradle.java.home`-এ pinned JDK 21 (`C:/Users/Lenovo/.jdks/jbr-21.0.13.1`)
- Android SDK: `ANDROID_HOME` অথবা `%LOCALAPPDATA%\Android\Sdk`
- Build output: `app\build\outputs\apk\debug\app-debug.apk`
- Script চালানোর পর copy: `app 2\Hide-debug.apk`

## যাচাই (verification)

- `assembleDebug` — সফল, কোনো Kotlin warning নেই।
- `lintDebug` — **0 errors**। শুধু AndroidX dependency-র নতুন version সংক্রান্ত সাধারণ সতর্কতা রয়েছে (project-এর pinned সংস্করণ ইচ্ছাকৃতভাবে পরিবর্তন করা হয়নি)।
- Emulator (`Medium_Phone_API_37.0`) + live backend + বট প্লেয়ার দিয়ে পরীক্ষা:
  - Normal Player: নিজের সবুজ marker ও pin; active Normal teammate-এর live marker; Impostor-এর নির্ধারিত সময়ে লাল approximate ping।
  - Impostor: নিজের লাল marker ও pin; sweep timer; প্রথম sweep-এর পর ২ জন active Normal Player-এর দুটি target ping একসাথে; Play ট্যাবের Ping intel ও sweep progress।
  - ম্যাপ drag করলে auto-follow থামে, আবার crosshair চাপলে নিজের লোকেশনে ফিরে আসে।
  - Marker-এ tap করলে dark themed info window দেখা যায়।
- পরীক্ষা শুধু emulator-এ করা হয়েছে; আলাদা করে কোনো physical phone-এ QA করা হয়নি।

## ফোল্ডার নোট

- `app 01` — আগের redesign (Hide 2.0), অপরিবর্তিত।
- `app 2` — এই নতুন সংস্করণ (Hide 2.1)।
- `Hide/server.ts` — রেফারেন্স backend; পরিবর্তন করা হয়নি।
