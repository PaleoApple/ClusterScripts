#!/bin/bash

SYSTEM_DIR="/cluster/research-groups/mccarty/Raphael/VL42C_antonVHP101Cseed001_taglessIDRff/Batch1/"
MASTER_DIR="$SYSTEM_DIR/master"
WORK_DIR="$HOME/batch_work"
TOTAL_BATCHES=2

for (( batch=1; batch<=TOTAL_BATCHES; batch++ ))
do
    BATCH_ID=$(printf "%02d" "$batch")
    BATCH_DIR="$WORK_DIR/batch_$BATCH_ID"
    ARCHIVE_DIR="$SYSTEM_DIR/replica_batch_$BATCH_ID"

    echo "=== [Batch $BATCH_ID] Starting ==="

    # Clean + prepare working dir
    rm -rf "$BATCH_DIR"
    mkdir -p "$BATCH_DIR/logs"
    cp "$MASTER_DIR"/* "$BATCH_DIR/"

    pushd "$BATCH_DIR" > /dev/null

    # Submit jobs, capture cluster ID
    JOB_ID=$(condor_submit gmx_replicas1.submit | awk '/submitted to cluster/ {print $6}' | tr -d '.')
    echo "Submitted batch $BATCH_ID to cluster $JOB_ID"

    # Wait for cluster jobs to complete
    echo "Waiting for jobs to finish (condor_wait logs/mdrun.cluster.log)..."
    if ! condor_wait logs/mdrun.cluster.log; then
        echo "Error: condor_wait failed for batch $BATCH_ID."
        popd > /dev/null
        continue
    fi

    popd > /dev/null

    # Archive output
    echo "Archiving batch $BATCH_ID to $ARCHIVE_DIR..."
    mkdir -p "$ARCHIVE_DIR"
    rsync -a "$BATCH_DIR/" "$ARCHIVE_DIR/"

    # Clean up
    rm -rf "$BATCH_DIR"
    echo "=== [Batch $BATCH_ID] Complete ==="
done
