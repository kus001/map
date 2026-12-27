#!/bin/bash

set -e

echo
echo "Starting rebuild!!"

export NVM_DIR="/root/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

cd ~/map || exit 1

echo
echo "Pulling new code..."

# Pulls the new code and for any changes that have a difference defaults to the remote.
git fetch origin
git reset --hard origin/main

echo "Stopping Python server..."

# Find the PID of the running main.py process and kill it. This is required because the server doesn't have enough
# memory to run multiple instances of the server at the same time.
# It doesn't even have enough RAM to even run the build process while the server is running :(
PID=$(pgrep -f "[p]ython3 main.py" | head -n 1)

if [ -n "$PID" ]; then
    ps -p "$PID" -o pid,%mem,args
    kill "$PID"
    sleep 1
else
    echo "No main.py process found."
fi

echo
echo "Building frontend..."

cd frontend
export VITE_BUILD_TIME="$(date '+%Y-%m-%d %H:%M:%S %Z')"        # Creates a variable that can be used in the frontend to display the build time.
npm run build

echo
echo "Restarting PM2..."

pm2 startOrRestart ecosystem.config.cjs                         # Starts the server using PM2. If the server is already running, it will restart it.
cd ..

echo
echo "Starting Python..."

nohup python3 main.py > output.log 2>&1 &                       # Starts the Python server in the background and sends the output to output.log.

echo "Done. Built new code! See main.py output in output.log."
