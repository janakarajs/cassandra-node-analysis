#!/bin/bash

################################################################################
# Cassandra Node Analysis Script
# This script performs comprehensive node analysis with Cassandra running
################################################################################

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
CASSANDRA_HOST="${CASSANDRA_HOST:-localhost}"
CASSANDRA_PORT="${CASSANDRA_PORT:-9042}"
CQLSH_PATH="${CQLSH_PATH:-cqlsh}"
NODETOOL_PATH="${NODETOOL_PATH:-nodetool}"
LOG_FILE="cassandra_analysis_$(date +%Y%m%d_%H%M%S).log"

################################################################################
# Helper Functions
################################################################################

log() {
    echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')]${NC} $1" | tee -a "$LOG_FILE"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1" | tee -a "$LOG_FILE"
}

warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1" | tee -a "$LOG_FILE"
}

info() {
    echo -e "${BLUE}[INFO]${NC} $1" | tee -a "$LOG_FILE"
}

print_header() {
    echo -e "\n${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}\n"
}

check_command() {
    if ! command -v "$1" &> /dev/null; then
        error "Command '$1' not found. Please install it or set the correct path."
        return 1
    fi
    return 0
}

################################################################################
# Cassandra Status Checks
################################################################################

check_cassandra_running() {
    print_header "Checking Cassandra Status"
    
    if pgrep -f "cassandra" > /dev/null; then
        log "✓ Cassandra process is running"
        ps aux | grep -i cassandra | grep -v grep | tee -a "$LOG_FILE"
        return 0
    else
        error "✗ Cassandra process is not running"
        return 1
    fi
}

check_cassandra_port() {
    print_header "Checking Cassandra Ports"
    
    # Check CQL port (9042)
    if nc -z "$CASSANDRA_HOST" "$CASSANDRA_PORT" 2>/dev/null; then
        log "✓ CQL port $CASSANDRA_PORT is open on $CASSANDRA_HOST"
    else
        warning "✗ CQL port $CASSANDRA_PORT is not accessible on $CASSANDRA_HOST"
    fi
    
    # Check JMX port (7199)
    if nc -z "$CASSANDRA_HOST" 7199 2>/dev/null; then
        log "✓ JMX port 7199 is open"
    else
        warning "✗ JMX port 7199 is not accessible"
    fi
    
    # Check inter-node communication port (7000)
    if nc -z "$CASSANDRA_HOST" 7000 2>/dev/null; then
        log "✓ Inter-node port 7000 is open"
    else
        warning "✗ Inter-node port 7000 is not accessible"
    fi
}

################################################################################
# Node Analysis Functions
################################################################################

analyze_cluster_status() {
    print_header "Cluster Status Analysis"
    
    if ! check_command "$NODETOOL_PATH"; then
        return 1
    fi
    
    log "Fetching cluster status..."
    $NODETOOL_PATH status | tee -a "$LOG_FILE"
    
    echo "" | tee -a "$LOG_FILE"
    log "Node information:"
    $NODETOOL_PATH info | tee -a "$LOG_FILE"
}

analyze_node_health() {
    print_header "Node Health Analysis"
    
    if ! check_command "$NODETOOL_PATH"; then
        return 1
    fi
    
    # Check gossip info
    log "Gossip information:"
    $NODETOOL_PATH gossipinfo | head -20 | tee -a "$LOG_FILE"
    
    echo "" | tee -a "$LOG_FILE"
    
    # Check for any down nodes
    log "Checking for down nodes..."
    DOWN_NODES=$($NODETOOL_PATH status | grep -c "DN")
    if [ "$DOWN_NODES" -gt 0 ]; then
        error "Found $DOWN_NODES down node(s)"
    else
        log "✓ All nodes are up"
    fi
    
    # Check heap usage
    echo "" | tee -a "$LOG_FILE"
    log "Heap memory usage:"
    $NODETOOL_PATH info | grep -i "heap" | tee -a "$LOG_FILE"
}

analyze_latency() {
    print_header "Latency Analysis"
    
    if ! check_command "$NODETOOL_PATH"; then
        return 1
    fi
    
    log "Read latency statistics:"
    $NODETOOL_PATH proxyhistograms | grep -A 5 "Read Latency" | tee -a "$LOG_FILE"
    
    echo "" | tee -a "$LOG_FILE"
    log "Write latency statistics:"
    $NODETOOL_PATH proxyhistograms | grep -A 5 "Write Latency" | tee -a "$LOG_FILE"
    
    echo "" | tee -a "$LOG_FILE"
    log "Table statistics:"
    $NODETOOL_PATH tablestats | head -50 | tee -a "$LOG_FILE"
}

analyze_compaction() {
    print_header "Compaction Analysis"
    
    if ! check_command "$NODETOOL_PATH"; then
        return 1
    fi
    
    log "Compaction statistics:"
    $NODETOOL_PATH compactionstats | tee -a "$LOG_FILE"
    
    echo "" | tee -a "$LOG_FILE"
    log "Compaction history:"
    $NODETOOL_PATH compactionhistory | head -20 | tee -a "$LOG_FILE"
}

analyze_thread_pools() {
    print_header "Thread Pool Analysis"
    
    if ! check_command "$NODETOOL_PATH"; then
        return 1
    fi
    
    log "Thread pool statistics:"
    $NODETOOL_PATH tpstats | tee -a "$LOG_FILE"
}

check_keyspaces() {
    print_header "Keyspace Analysis"
    
    if ! check_command "$CQLSH_PATH"; then
        return 1
    fi
    
    log "Available keyspaces:"
    echo "DESCRIBE KEYSPACES;" | $CQLSH_PATH "$CASSANDRA_HOST" "$CASSANDRA_PORT" 2>/dev/null | tee -a "$LOG_FILE"
    
    echo "" | tee -a "$LOG_FILE"
    log "Keyspace details:"
    $NODETOOL_PATH describecluster | tee -a "$LOG_FILE"
}

perform_ping_test() {
    print_header "Network Latency Test"
    
    log "Performing ping test to $CASSANDRA_HOST..."
    
    if ping -c 10 "$CASSANDRA_HOST" > /dev/null 2>&1; then
        PING_RESULT=$(ping -c 10 "$CASSANDRA_HOST" | tail -1)
        log "Ping statistics: $PING_RESULT"
    else
        warning "Unable to ping $CASSANDRA_HOST"
    fi
}

analyze_disk_usage() {
    print_header "Disk Usage Analysis"
    
    log "Cassandra data directory disk usage:"
    
    # Common Cassandra data directories
    DATA_DIRS=("/var/lib/cassandra" "/opt/cassandra/data" "$HOME/cassandra/data")
    
    for dir in "${DATA_DIRS[@]}"; do
        if [ -d "$dir" ]; then
            log "Directory: $dir"
            du -sh "$dir" 2>/dev/null | tee -a "$LOG_FILE"
            df -h "$dir" 2>/dev/null | tee -a "$LOG_FILE"
            echo "" | tee -a "$LOG_FILE"
        fi
    done
}

generate_summary() {
    print_header "Analysis Summary"
    
    log "Analysis completed at $(date)"
    log "Full log saved to: $LOG_FILE"
    
    echo "" | tee -a "$LOG_FILE"
    info "Key Metrics Summary:"
    
    if check_command "$NODETOOL_PATH"; then
        # Get load
        LOAD=$($NODETOOL_PATH status | grep "^UN" | awk '{print $3}' | head -1)
        log "  - Node Load: $LOAD"
        
        # Get uptime
        UPTIME=$($NODETOOL_PATH info | grep "Uptime" | awk '{print $3, $4}')
        log "  - Uptime: $UPTIME"
        
        # Get pending tasks
        PENDING=$($NODETOOL_PATH tpstats | grep "Pending" | wc -l)
        log "  - Pending tasks: $PENDING"
    fi
}

################################################################################
# Main Execution
################################################################################

main() {
    clear
    echo -e "${GREEN}"
    echo "╔════════════════════════════════════════════════════════════╗"
    echo "║        Cassandra Node Analysis Script                     ║"
    echo "║        Comprehensive Health & Performance Check           ║"
    echo "╚════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    log "Starting Cassandra node analysis..."
    log "Target: $CASSANDRA_HOST:$CASSANDRA_PORT"
    echo ""
    
    # Check if Cassandra is running
    if ! check_cassandra_running; then
        error "Cassandra is not running. Please start Cassandra first."
        exit 1
    fi
    
    # Perform all checks
    check_cassandra_port
    analyze_cluster_status
    analyze_node_health
    analyze_latency
    analyze_compaction
    analyze_thread_pools
    check_keyspaces
    perform_ping_test
    analyze_disk_usage
    generate_summary
    
    echo ""
    log "Analysis complete! Check $LOG_FILE for detailed results."
}

# Run main function
main "$@"
