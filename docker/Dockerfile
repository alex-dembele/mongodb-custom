# MongoDB Custom Image - Multi-Architecture Support
# Supports: linux/amd64, linux/arm64
# Base: Official MongoDB 7.0

ARG MONGODB_VERSION=7.0
FROM mongo:${MONGODB_VERSION}

# Metadata
LABEL maintainer="DevOps Team <devops@company.com>"
LABEL description="MongoDB custom image with initialization scripts"
LABEL version="1.0.0"
LABEL architecture="multi"

# Environment variables
ENV MONGO_INITDB_ROOT_USERNAME=admin \
    MONGO_INITDB_ROOT_PASSWORD=changeme \
    MONGO_INITDB_DATABASE=appdb \
    TZ=UTC

# Install additional tools (useful for debugging and operations)
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    curl \
    vim \
    net-tools \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Copy custom initialization scripts
# These scripts will run automatically when the container starts for the first time
COPY docker-entrypoint-initdb.d/*.sh /docker-entrypoint-initdb.d/

# Ensure scripts are executable
RUN chmod +x /docker-entrypoint-initdb.d/*.sh 2>/dev/null || true

# Create directory for custom configurations
RUN mkdir -p /etc/mongo/custom

# Health check configuration
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
    CMD mongo --eval "db.adminCommand('ping')" || exit 1

# Expose MongoDB port
EXPOSE 27017

# Use official entrypoint
ENTRYPOINT ["docker-entrypoint.sh"]

# Default command
CMD ["mongod"]