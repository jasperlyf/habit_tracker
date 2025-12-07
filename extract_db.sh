#!/bin/bash

# ---- CONFIG ----
BUNDLE_ID="com.example.habitTracker"     # <-- CHANGE THIS to your actual bundle id
OUTPUT_PATH="/Users/jasperlyf/Developer/habit_tracker/habit_tracker.db"
# ----------------

echo "🔍 Finding app container…"

APP_PATH=$(xcrun simctl get_app_container booted "$BUNDLE_ID" data 2>/dev/null)

if [ -z "$APP_PATH" ]; then
  echo "❌ Could not find the app container."
  echo "Make sure the simulator is running and the app is installed."
  exit 1
fi

DB_PATH="$APP_PATH/Documents/habit_tracker.db"

if [ ! -f "$DB_PATH" ]; then
  echo "❌ DB not found at:"
  echo "   $DB_PATH"
  echo "Check your filename or database init."
  exit 1
fi

echo "📦 Copying DB from:"
echo "   $DB_PATH"
echo "➡️  To:"
echo "   $OUTPUT_PATH"

cp "$DB_PATH" "$OUTPUT_PATH"

echo "✅ Done! DB extracted to:"
echo "   $OUTPUT_PATH"
