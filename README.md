# Afromaxx

Afromaxx is an iOS grooming and fitness app for Black and ethnic people. You answer a few questions about your hair, skin, body and goals, and it builds a personal 12-week plan you can check off week by week.

**Status:** a personal side project. It hasn't been released on the App Store.

## Features

- **Advice that fits you:** routines for textured hair (3a to 4c), locs, waves and melanin-rich skin.
- **12-week plan:** skincare, haircare, workouts and style, with something new each week.
- **Dream look:** pick someone whose style you like, and the plan takes cues from their hair, clothes and training.
- **Progress tracking:** check off each action and see how far you've come.
- **Age-aware:** younger users get gentler advice, with no strong skincare actives or calorie targets.

## How it works

1. The SwiftUI app collects the answers and signs the user in with Supabase.
2. A Supabase Edge Function checks the user's token, cleans up the input and limits each account to five plans a day.
3. The function asks GPT-4o for a plan as JSON, checks that it is complete, and sends it back.

The OpenAI key stays on the server and is never in the app. Login tokens are stored in the iOS Keychain.

## Tech stack

| Area | Tools |
| --- | --- |
| App | Swift, SwiftUI, StoreKit 2 (iOS 17+) |
| Backend | Supabase Auth, Postgres, Edge Functions (TypeScript) |
| AI | OpenAI GPT-4o |

## Run it locally

You need Xcode and a Supabase project.

1. Put your project URL and anon key in `SupabaseConfig`.
2. Set up the backend:

   ```sh
   supabase link --project-ref YOUR_PROJECT_REF
   supabase db push
   supabase secrets set OPENAI_API_KEY=YOUR_KEY
   supabase functions deploy generate-plan
   ```

3. Open the project in Xcode and run it. Debug builds have a button to skip payment.

## Project structure

```text
Afromaxx/                          iOS app
supabase/functions/generate-plan   Prompt, validation and OpenAI call
supabase/migrations                Table for the daily limit
```
