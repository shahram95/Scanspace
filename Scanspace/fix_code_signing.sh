#!/bin/bash

# Scanspace Code Signing Fix Script
# This script helps configure automatic code signing for the Scanspace project

set -e

echo "🔧 Scanspace Code Signing Configuration Script"
echo "=============================================="
echo ""

# Check if we're in the right directory
if [ ! -f "Scanspace.xcodeproj/project.pbxproj" ]; then
    echo "❌ Error: Scanspace.xcodeproj not found in current directory"
    echo "Please run this script from the project root directory"
    exit 1
fi

echo "✅ Found Scanspace.xcodeproj"
echo ""

# Get user input for bundle identifier
read -p "Enter your name for bundle identifier (e.g., 'john' for com.john.Scanspace): " username

if [ -z "$username" ]; then
    echo "❌ Error: Name cannot be empty"
    exit 1
fi

BUNDLE_ID="com.${username}.Scanspace"
echo "Bundle identifier will be set to: $BUNDLE_ID"
echo ""

# Create backup
BACKUP_FILE="project.pbxproj.backup.$(date +%Y%m%d_%H%M%S)"
cp "Scanspace.xcodeproj/project.pbxproj" "Scanspace.xcodeproj/$BACKUP_FILE"
echo "✅ Created backup: $BACKUP_FILE"
echo ""

# Update project.pbxproj
PROJECT_FILE="Scanspace.xcodeproj/project.pbxproj"

echo "🔄 Updating code signing settings..."

# Set automatic code signing
sed -i '' 's/CODE_SIGN_STYLE = Manual;/CODE_SIGN_STYLE = Automatic;/g' "$PROJECT_FILE"

# Set code signing identity
sed -i '' 's/CODE_SIGN_IDENTITY = "[^"]*";/CODE_SIGN_IDENTITY = "Apple Development";/g' "$PROJECT_FILE"
sed -i '' 's/"CODE_SIGN_IDENTITY\[sdk=iphoneos\*\]" = "[^"]*";/"CODE_SIGN_IDENTITY[sdk=iphoneos*]" = "Apple Development";/g' "$PROJECT_FILE"

# Update bundle identifier
sed -i '' "s/PRODUCT_BUNDLE_IDENTIFIER = \"[^\"]*\";/PRODUCT_BUNDLE_IDENTIFIER = \"$BUNDLE_ID\";/g" "$PROJECT_FILE"

# Remove specific team IDs to let Xcode choose automatically
sed -i '' 's/DEVELOPMENT_TEAM = "[^"]*";/DEVELOPMENT_TEAM = "";/g' "$PROJECT_FILE"

# Remove provisioning profiles
sed -i '' 's/PROVISIONING_PROFILE_SPECIFIER = "[^"]*";/PROVISIONING_PROFILE_SPECIFIER = "";/g' "$PROJECT_FILE"

echo "✅ Updated project settings"
echo ""

echo "📋 Changes applied:"
echo "  • Code Signing Style: Automatic"
echo "  • Code Signing Identity: Apple Development"
echo "  • Bundle Identifier: $BUNDLE_ID"
echo "  • Development Team: (empty - Xcode will set automatically)"
echo ""

echo "🎯 Next steps:"
echo "  1. Open Scanspace.xcodeproj in Xcode"
echo "  2. Select the Scanspace target"
echo "  3. Go to Signing & Capabilities tab"
echo "  4. Select your 'Personal Team' in the Team dropdown"
echo "  5. Verify the bundle identifier is: $BUNDLE_ID"
echo "  6. Clean and rebuild (Product → Clean Build Folder)"
echo ""

echo "✅ Script completed successfully!"
echo ""
echo "If you need to restore the backup, run:"
echo "  cp Scanspace.xcodeproj/$BACKUP_FILE Scanspace.xcodeproj/project.pbxproj"
