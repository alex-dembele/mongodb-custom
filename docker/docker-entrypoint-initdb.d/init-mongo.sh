#!/bin/bash
# MongoDB Initialization Script
# This script runs automatically on first container startup
# It creates databases, users, and initial collections

set -e

echo "=================================================="
echo "MongoDB Custom Initialization Script"
echo "=================================================="
echo "Starting at: $(date)"
echo ""

# Variables from environment or defaults
DB_NAME="${MONGO_INITDB_DATABASE:-appdb}"
APP_USER="${MONGO_APP_USER:-appuser}"
APP_PASSWORD="${MONGO_APP_PASSWORD:-apppassword}"

echo "Configuration:"
echo "  - Database: ${DB_NAME}"
echo "  - App User: ${APP_USER}"
echo "  - Root User: ${MONGO_INITDB_ROOT_USERNAME}"
echo ""

# Wait for MongoDB to be ready
echo "Waiting for MongoDB to be ready..."
until mongosh --quiet --eval "db.adminCommand('ping')" > /dev/null 2>&1; do
    echo "   Still waiting..."
    sleep 2
done
echo "MongoDB is ready!"
echo ""

# Create application database and user
echo "Creating application database and user..."
mongosh --quiet <<EOF
use ${DB_NAME}

// Create application user with readWrite permissions
db.createUser({
    user: "${APP_USER}",
    pwd: "${APP_PASSWORD}",
    roles: [
        {
            role: "readWrite",
            db: "${DB_NAME}"
        }
    ]
});

// Create initial collections with validation schema
db.createCollection("users", {
    validator: {
        \$jsonSchema: {
            bsonType: "object",
            required: ["username", "email", "createdAt"],
            properties: {
                username: {
                    bsonType: "string",
                    description: "Username must be a string and is required"
                },
                email: {
                    bsonType: "string",
                    pattern: "^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}\$",
                    description: "Email must be a valid email address"
                },
                createdAt: {
                    bsonType: "date",
                    description: "Creation date is required"
                },
                updatedAt: {
                    bsonType: "date"
                }
            }
        }
    }
});

db.createCollection("sessions", {
    validator: {
        \$jsonSchema: {
            bsonType: "object",
            required: ["userId", "token", "createdAt", "expiresAt"],
            properties: {
                userId: {
                    bsonType: "objectId"
                },
                token: {
                    bsonType: "string"
                },
                createdAt: {
                    bsonType: "date"
                },
                expiresAt: {
                    bsonType: "date"
                }
            }
        }
    }
});

db.createCollection("logs", {
    validator: {
        \$jsonSchema: {
            bsonType: "object",
            required: ["level", "message", "timestamp"],
            properties: {
                level: {
                    enum: ["debug", "info", "warn", "error"],
                    description: "Log level"
                },
                message: {
                    bsonType: "string"
                },
                timestamp: {
                    bsonType: "date"
                }
            }
        }
    }
});

// Create indexes for performance
db.users.createIndex({ "username": 1 }, { unique: true });
db.users.createIndex({ "email": 1 }, { unique: true });
db.users.createIndex({ "createdAt": -1 });

db.sessions.createIndex({ "userId": 1 });
db.sessions.createIndex({ "token": 1 }, { unique: true });
db.sessions.createIndex({ "expiresAt": 1 }, { expireAfterSeconds: 0 });

db.logs.createIndex({ "timestamp": -1 });
db.logs.createIndex({ "level": 1, "timestamp": -1 });

// Insert sample data (optional, for testing)
db.users.insertOne({
    username: "admin",
    email: "admin@example.com",
    role: "administrator",
    createdAt: new Date(),
    updatedAt: new Date()
});

print("Collections created successfully");
print("Indexes created successfully");
print("Sample data inserted");

EOF

echo ""
echo "=================================================="
echo "MongoDB initialization completed successfully!"
echo "=================================================="
echo "Completed at: $(date)"
echo ""
echo "Summary:"
echo "  - Database '${DB_NAME}' created"
echo "  - User '${APP_USER}' created with readWrite permissions"
echo "  - Collections: users, sessions, logs"
echo "  - Indexes configured for optimal performance"
echo "  - Sample admin user created"
echo ""
echo "Connection strings:"
echo "  Admin:  mongodb://${MONGO_INITDB_ROOT_USERNAME}:***@localhost:27017/admin"
echo "  App:    mongodb://${APP_USER}:***@localhost:27017/${DB_NAME}"
echo ""