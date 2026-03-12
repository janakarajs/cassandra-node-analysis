# Cassandra Node Analysis Script

A comprehensive shell script for analyzing Apache Cassandra node health, performance, and cluster status.

## Features

- **Cluster Status Analysis**: Check node status, cluster health, and gossip information
- **Latency Monitoring**: Analyze read/write latency statistics and proxy histograms
- **Health Checks**: Monitor heap usage, thread pools, and compaction statistics
- **Network Testing**: Perform ping tests and port connectivity checks
- **Disk Usage Analysis**: Monitor Cassandra data directory disk usage
- **Keyspace Information**: List and describe keyspaces in the cluster

## Prerequisites

- Apache Cassandra installed and running
- `nodetool` command available in PATH
- `cqlsh` command available in PATH (optional)
- `nc` (netcat) for port checking
- Bash shell

## Usage

### Basic Usage

```bash
./cassandra_node_analysis.sh
```

### Custom Configuration

You can override default settings using environment variables:

```bash
# Custom Cassandra host
CASSANDRA_HOST=192.168.1.100 ./cassandra_node_analysis.sh

# Custom port
CASSANDRA_PORT=9043 ./cassandra_node_analysis.sh

# Custom nodetool path
NODETOOL_PATH=/opt/cassandra/bin/nodetool ./cassandra_node_analysis.sh
```

## Configuration Options

| Variable | Default | Description |
|----------|---------|-------------|
| `CASSANDRA_HOST` | localhost | Cassandra host to connect to |
| `CASSANDRA_PORT` | 9042 | CQL port |
| `CQLSH_PATH` | cqlsh | Path to cqlsh command |
| `NODETOOL_PATH` | nodetool | Path to nodetool command |

## Output

The script generates:
- Colored console output with real-time analysis
- Detailed log file: `cassandra_analysis_YYYYMMDD_HHMMSS.log`

## Analysis Sections

1. **Cassandra Status Check**: Verifies if Cassandra process is running
2. **Port Connectivity**: Checks CQL (9042), JMX (7199), and inter-node (7000) ports
3. **Cluster Status**: Shows node status and cluster information
4. **Node Health**: Analyzes gossip info, down nodes, and heap usage
5. **Latency Statistics**: Read/write latency and table statistics
6. **Compaction Analysis**: Current compaction stats and history
7. **Thread Pool Stats**: Thread pool utilization and pending tasks
8. **Keyspace Information**: Lists keyspaces and cluster details
9. **Network Latency**: Ping test results
10. **Disk Usage**: Data directory disk usage analysis

## Example Output

```
╔════════════════════════════════════════════════════════════╗
║        Cassandra Node Analysis Script                     ║
║        Comprehensive Health & Performance Check           ║
╚════════════════════════════════════════════════════════════╝

[2026-03-12 15:33:00] Starting Cassandra node analysis...
[2026-03-12 15:33:00] Target: localhost:9042

========================================
Checking Cassandra Status
========================================

[2026-03-12 15:33:00] ✓ Cassandra process is running
...
```

## License

MIT License

## Author

Created for Cassandra cluster monitoring and analysis
