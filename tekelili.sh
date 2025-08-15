#!/bin/bash
# Tekelili wrapper script with PostgreSQL lib path
DYLD_LIBRARY_PATH="/opt/homebrew/Cellar/postgresql@15/15.13/lib" ./build/debug/tekelili "$@"