#!/bin/bash
# Docker Multi-Architecture Build Script
# Builds and pushes MongoDB custom image for amd64 and arm64

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
DOCKER_DIR="${PROJECT_ROOT}/docker"
VERSION_FILE="${PROJECT_ROOT}/VERSION"

# Read version from VERSION file
if [ -f "$VERSION_FILE" ]; then
    VERSION=$(cat "$VERSION_FILE" | tr -d '[:space:]')
else
    VERSION="latest"
fi

# Default configuration
REGISTRY="${DOCKER_REGISTRY:-docker.io}"
NAMESPACE="${DOCKER_NAMESPACE:-mycompany}"
IMAGE_NAME="${DOCKER_IMAGE_NAME:-mongodb-custom}"
MONGODB_VERSION="${MONGODB_VERSION:-7.0}"
PLATFORMS="${DOCKER_PLATFORMS:-linux/amd64,linux/arm64}"
PUSH="${DOCKER_PUSH:-false}"

# Full image reference
IMAGE_FULL="${REGISTRY}/${NAMESPACE}/${IMAGE_NAME}"

# Functions
print_header() {
    echo -e "${BLUE}=================================================="
    echo -e "$1"
    echo -e "==================================================${NC}"
}

print_info() {
    echo -e "${GREEN}ℹ  $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}  $1${NC}"
}

print_error() {
    echo -e "${RED} $1${NC}"
}

print_success() {
    echo -e "${GREEN} $1${NC}"
}

check_requirements() {
    print_header "🔍 Checking Requirements"
    
    # Check Docker
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not installed"
        exit 1
    fi
    print_info "Docker: $(docker --version)"
    
    # Check buildx
    if ! docker buildx version &> /dev/null; then
        print_error "Docker buildx is not available"
        exit 1
    fi
    print_info "Buildx: $(docker buildx version)"
    
    # Check if Dockerfile exists
    if [ ! -f "${DOCKER_DIR}/Dockerfile" ]; then
        print_error "Dockerfile not found at ${DOCKER_DIR}/Dockerfile"
        exit 1
    fi
    print_info "Dockerfile: Found"
    
    print_success "All requirements met"
    echo ""
}

show_configuration() {
    print_header "Build Configuration"
    echo -e "${BLUE}Registry:${NC}       ${REGISTRY}"
    echo -e "${BLUE}Namespace:${NC}      ${NAMESPACE}"
    echo -e "${BLUE}Image Name:${NC}     ${IMAGE_NAME}"
    echo -e "${BLUE}Version:${NC}        ${VERSION}"
    echo -e "${BLUE}MongoDB:${NC}        ${MONGODB_VERSION}"
    echo -e "${BLUE}Platforms:${NC}      ${PLATFORMS}"
    echo -e "${BLUE}Push:${NC}           ${PUSH}"
    echo ""
    echo -e "${BLUE}Full Image:${NC}     ${IMAGE_FULL}:${VERSION}"
    echo -e "${BLUE}            ${NC}     ${IMAGE_FULL}:latest"
    echo ""
}

setup_buildx() {
    print_header "🔧 Setting up Buildx Builder"
    
    BUILDER_NAME="mongodb-custom-builder"
    
    # Check if builder exists
    if docker buildx inspect "$BUILDER_NAME" &> /dev/null; then
        print_info "Builder '$BUILDER_NAME' already exists"
    else
        print_info "Creating new builder '$BUILDER_NAME'"
        docker buildx create --name "$BUILDER_NAME" --driver docker-container --bootstrap
    fi
    
    # Use the builder
    docker buildx use "$BUILDER_NAME"
    
    # Inspect builder
    print_info "Builder platforms:"
    docker buildx inspect --bootstrap | grep Platforms
    
    print_success "Buildx builder ready"
    echo ""
}

build_image() {
    print_header " Building Multi-Architecture Image"
    
    cd "$DOCKER_DIR"
    
    BUILD_ARGS=(
        --platform "$PLATFORMS"
        --build-arg "MONGODB_VERSION=${MONGODB_VERSION}"
        --tag "${IMAGE_FULL}:${VERSION}"
        --tag "${IMAGE_FULL}:latest"
        --file Dockerfile
    )
    
    if [ "$PUSH" = "true" ]; then
        BUILD_ARGS+=(--push)
        print_info "Image will be pushed to registry"
    else
        BUILD_ARGS+=(--load)
        print_warning "Image will only be built locally (not pushed)"
    fi
    
    print_info "Starting build..."
    echo ""
    
    docker buildx build "${BUILD_ARGS[@]}" .
    
    print_success "Build completed successfully"
    echo ""
}

show_results() {
    print_header "Build Results"
    
    if [ "$PUSH" = "true" ]; then
        echo -e "${GREEN}Images pushed to registry:${NC}"
        echo "  - ${IMAGE_FULL}:${VERSION}"
        echo "  - ${IMAGE_FULL}:latest"
        echo ""
        echo -e "${GREEN}Pull commands:${NC}"
        echo "  docker pull ${IMAGE_FULL}:${VERSION}"
        echo "  docker pull ${IMAGE_FULL}:latest"
    else
        echo -e "${YELLOW}Images built locally (not pushed)${NC}"
        echo ""
        echo -e "${GREEN}Available images:${NC}"
        docker images | grep "$IMAGE_NAME" || echo "  (Run with DOCKER_PUSH=true to push)"
    fi
    
    echo ""
    print_success "All done!"
}

show_usage() {
    cat << EOF
Usage: $0 [OPTIONS]

Build multi-architecture Docker image for MongoDB custom.

OPTIONS:
    -h, --help              Show this help message
    -p, --push              Push images to registry
    -v, --version VERSION   Specify version tag (default: from VERSION file)
    
ENVIRONMENT VARIABLES:
    DOCKER_REGISTRY         Registry URL (default: docker.io)
    DOCKER_NAMESPACE        Docker namespace/org (default: mycompany)
    DOCKER_IMAGE_NAME       Image name (default: mongodb-custom)
    DOCKER_PUSH             Push to registry (default: false)
    DOCKER_PLATFORMS        Target platforms (default: linux/amd64,linux/arm64)
    MONGODB_VERSION         MongoDB version (default: 7.0)

EXAMPLES:
    # Build locally without pushing
    $0
    
    # Build and push to registry
    $0 --push
    
    # Build with custom version
    $0 --version 1.2.3 --push
    
    # Build with environment variables
    DOCKER_NAMESPACE=myorg DOCKER_PUSH=true $0

EOF
}

# Main script
main() {
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_usage
                exit 0
                ;;
            -p|--push)
                PUSH="true"
                shift
                ;;
            -v|--version)
                VERSION="$2"
                shift 2
                ;;
            *)
                print_error "Unknown option: $1"
                show_usage
                exit 1
                ;;
        esac
    done
    
    print_header "MongoDB Custom - Multi-Arch Build Script"
    echo ""
    
    check_requirements
    show_configuration
    
    # Confirm if pushing
    if [ "$PUSH" = "true" ]; then
        print_warning "You are about to push images to ${IMAGE_FULL}"
        read -p "Continue? (y/N): " -n 1 -r
        echo ""
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            print_info "Build cancelled"
            exit 0
        fi
    fi
    
    setup_buildx
    build_image
    show_results
}

# Run main function
main "$@"