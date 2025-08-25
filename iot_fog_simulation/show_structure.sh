#!/bin/bash
echo "IoT Fog Computing Simulation Directory Structure:"
echo "================================================"
tree . 2>/dev/null || find . -type d | sed 's|[^/]*/|- |g'
echo ""
echo "Key Files:"
echo "----------"
echo "• run_simulation.py - Main simulation runner"
echo "• scripts/ - Core simulation modules"
echo "• data/ - Generated and processed data"
echo "• results/ - Efficiency analysis results"
echo "• config/ - Network and SDN configuration"
echo "• logs/ - System logs and MQTT messages"
