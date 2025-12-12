#!/bin/bash

# Health Tracker Deployment Script
# This script handles the complete deployment process for Android and iOS

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
APP_NAME="Health Tracker"
VERSION="1.0.0"
BUILD_NUMBER=$(date +%Y%m%d%H%M%S)

echo -e "${BLUE}🚀 Starting $APP_NAME Deployment (v$VERSION)${NC}"
echo -e "${BLUE}Build Number: $BUILD_NUMBER${NC}"
echo "========================================"

# Function to print status messages
print_status() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Check prerequisites
check_prerequisites() {
    echo -e "\n${BLUE}🔍 Checking Prerequisites...${NC}"

    # Check Flutter
    if ! command -v flutter &> /dev/null; then
        print_error "Flutter is not installed or not in PATH"
        exit 1
    fi

    FLUTTER_VERSION=$(flutter --version | head -n 1 | awk '{print $2}')
    print_status "Flutter version: $FLUTTER_VERSION"

    # Check Flutter doctor
    echo "Running flutter doctor..."
    flutter doctor --suppress-analytics

    # Check Firebase CLI (optional)
    if command -v firebase &> /dev/null; then
        FIREBASE_VERSION=$(firebase --version)
        print_status "Firebase CLI version: $FIREBASE_VERSION"
    else
        print_warning "Firebase CLI not found - manual deployment required"
    fi

    # Check for Android SDK
    if [ -z "$ANDROID_HOME" ]; then
        print_warning "ANDROID_HOME not set - Android build may fail"
    else
        print_status "Android SDK found at: $ANDROID_HOME"
    fi

    print_status "Prerequisites check completed"
}

# Clean project
clean_project() {
    echo -e "\n${BLUE}🧹 Cleaning Project...${NC}"

    flutter clean
    print_status "Flutter clean completed"

    # Clean Android
    if [ -d "android" ]; then
        cd android
        ./gradlew clean
        cd ..
        print_status "Android clean completed"
    fi

    # Clean iOS (if on macOS)
    if [[ "$OSTYPE" == "darwin"* ]] && [ -d "ios" ]; then
        cd ios
        if command -v pod &> /dev/null; then
            pod deintegrate
            pod cache clean --all
        fi
        cd ..
        print_status "iOS clean completed"
    fi
}

# Get dependencies
get_dependencies() {
    echo -e "\n${BLUE}📦 Getting Dependencies...${NC}"

    flutter pub get
    print_status "Dependencies installed"

    # Install iOS pods (if on macOS)
    if [[ "$OSTYPE" == "darwin"* ]] && [ -d "ios" ]; then
        cd ios
        pod install
        cd ..
        print_status "iOS pods installed"
    fi
}

# Run tests
run_tests() {
    echo -e "\n${BLUE}🧪 Running Tests...${NC}"

    if flutter test --coverage; then
        print_status "All tests passed"
    else
        print_error "Tests failed - please fix before deployment"
        exit 1
    fi
}

# Analyze code
analyze_code() {
    echo -e "\n${BLUE}🔍 Analyzing Code...${NC}"

    if flutter analyze; then
        print_status "Code analysis passed"
    else
        print_error "Code analysis failed - please fix issues before deployment"
        exit 1
    fi
}

# Build Android APK
build_android() {
    echo -e "\n${BLUE}🤖 Building Android APK...${NC}"

    # Build APK
    flutter build apk --release --build-number=$BUILD_NUMBER
    print_status "Android APK built successfully"

    # Build App Bundle (recommended for Play Store)
    flutter build appbundle --release --build-number=$BUILD_NUMBER
    print_status "Android App Bundle built successfully"

    # Check output files
    if [ -f "build/app/outputs/flutter-apk/app-release.apk" ]; then
        APK_SIZE=$(du -h "build/app/outputs/flutter-apk/app-release.apk" | awk '{print $1}')
        print_status "APK Size: $APK_SIZE"
    fi

    if [ -f "build/app/outputs/bundle/release/app-release.aab" ]; then
        AAB_SIZE=$(du -h "build/app/outputs/bundle/release/app-release.aab" | awk '{print $1}')
        print_status "App Bundle Size: $AAB_SIZE"
    fi
}

# Build iOS (macOS only)
build_ios() {
    if [[ "$OSTYPE" != "darwin"* ]]; then
        print_warning "iOS build skipped - not on macOS"
        return
    fi

    echo -e "\n${BLUE}🍎 Building iOS...${NC}"

    flutter build ios --release --build-number=$BUILD_NUMBER
    print_status "iOS build completed"

    # Check if archive exists
    if [ -d "build/ios/archive" ]; then
        print_status "iOS archive created successfully"
    fi
}

# Generate deployment summary
generate_summary() {
    echo -e "\n${BLUE}📋 Deployment Summary${NC}"
    echo "========================================"
    echo "App Name: $APP_NAME"
    echo "Version: $VERSION"
    echo "Build Number: $BUILD_NUMBER"
    echo "Build Date: $(date)"
    echo ""

    # Android artifacts
    if [ -f "build/app/outputs/flutter-apk/app-release.apk" ]; then
        echo "📱 Android APK: build/app/outputs/flutter-apk/app-release.apk"
    fi
    if [ -f "build/app/outputs/bundle/release/app-release.aab" ]; then
        echo "📱 Android Bundle: build/app/outputs/bundle/release/app-release.aab"
    fi

    # iOS artifacts
    if [ -d "build/ios/archive" ]; then
        echo "🍎 iOS Archive: build/ios/archive/"
    fi

    echo ""
    echo "Next Steps:"
    echo "1. Test the builds on physical devices"
    echo "2. Upload Android Bundle to Google Play Console"
    echo "3. Archive and upload iOS build to App Store Connect"
    echo "4. Configure store listings and screenshots"
    echo "5. Submit for review"
    echo ""

    print_status "Deployment preparation completed!"
}

# Main deployment function
deploy() {
    local target=$1

    case $target in
        "android")
            build_android
            ;;
        "ios")
            build_ios
            ;;
        "both")
            build_android
            build_ios
            ;;
        "full")
            check_prerequisites
            clean_project
            get_dependencies
            run_tests
            analyze_code
            build_android
            build_ios
            generate_summary
            ;;
        *)
            echo "Usage: $0 {android|ios|both|full}"
            echo "  android - Build Android only"
            echo "  ios - Build iOS only"
            echo "  both - Build both platforms"
            echo "  full - Complete deployment pipeline"
            exit 1
            ;;
    esac
}

# Parse command line arguments
TARGET=${1:-"full"}

# Run deployment
deploy $TARGET

echo -e "\n${GREEN}🎉 Deployment completed successfully!${NC}"
echo -e "${BLUE}Check the build outputs above for next steps.${NC}"
