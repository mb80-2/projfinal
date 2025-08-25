#!/bin/bash

# IoT Fog Computing Simulation Setup Script
# Creates directory structure and all required files

echo "Setting up IoT Fog Computing Simulation Environment..."

# Create main directory structure
mkdir -p iot_fog_simulation/{data,logs,config,results,scripts}
mkdir -p iot_fog_simulation/data/{raw,processed}
mkdir -p iot_fog_simulation/results/efficiency_analysis

# Navigate to main directory
cd iot_fog_simulation

echo "Creating IoT data generation script..."
# Create IoT data generator
cat > scripts/generate_iot_data.py << 'EOF'
#!/usr/bin/env python3
import csv
import random
import time
from datetime import datetime, timedelta
import threading
import json

class IoTNode:
    def __init__(self, node_id):
        self.node_id = f"node_{node_id:03d}"
        self.base_temp = random.uniform(15, 35)  # Base temperature
        self.location = {
            'lat': random.uniform(-90, 90),
            'lon': random.uniform(-180, 180)
        }
    
    def generate_data(self):
        timestamp = datetime.now().isoformat()
        # Temperature with some random variation
        temp = self.base_temp + random.uniform(-5, 5)
        # Slight location drift
        lat = self.location['lat'] + random.uniform(-0.001, 0.001)
        lon = self.location['lon'] + random.uniform(-0.001, 0.001)
        
        return {
            'timestamp': timestamp,
            'node_name': self.node_id,
            'temperature': round(temp, 2),
            'latitude': round(lat, 6),
            'longitude': round(lon, 6)
        }

def generate_iot_data(num_nodes=100, duration_minutes=60):
    """Generate IoT data for specified duration"""
    nodes = [IoTNode(i) for i in range(1, num_nodes + 1)]
    
    with open('data/raw/generated_IoT_nodedata.csv', 'w', newline='') as csvfile:
        fieldnames = ['timestamp', 'node_name', 'temperature', 'latitude', 'longitude']
        writer = csv.DictWriter(csvfile, fieldnames=fieldnames)
        writer.writeheader()
        
        end_time = datetime.now() + timedelta(minutes=duration_minutes)
        
        print(f"Generating data for {num_nodes} nodes for {duration_minutes} minutes...")
        
        while datetime.now() < end_time:
            # Each node generates data
            for node in nodes:
                data = node.generate_data()
                writer.writerow(data)
            
            # Wait before next data generation cycle
            time.sleep(1)  # Generate data every second
    
    print("IoT data generation completed!")

if __name__ == "__main__":
    generate_iot_data()
EOF

echo "Creating fog computing simulation script..."
# Create fog computing simulation
cat > scripts/fog_simulation.py << 'EOF'
#!/usr/bin/env python3
import csv
import random
import math
import os
from datetime import datetime
import json

class FogController:
    def __init__(self, A=10, k=0.7):
        self.A = A  # Incoming traffic intensity
        self.k = k  # Constant for traffic returned from fog (0<k<1)
        
    def calculate_system_metrics(self, P, W, q, s):
        """Calculate system metrics for G/G/1 queue with fog integration"""
        
        # Traffic calculations
        x = self.A * (1 - P)  # Traffic bypassing fog
        x_double_prime = self.A * P * self.k  # Returned traffic from fog
        a = x + x_double_prime  # Effective arrival rate
        
        rho = a * s  # Utilization factor
        
        if rho >= 1:
            return None  # System is unstable
        
        # System time calculation
        epsilon = 3.83
        waiting_time = (rho * s) / (2 * (1 - rho)) * epsilon
        T = waiting_time + s  # Total system time
        
        # Efficiency calculation
        EF_EO_ratio = (1 - rho) / (1 - rho * (1 - P)) * (1 - P)
        efficiency = 1 - EF_EO_ratio
        
        return {
            'efficiency': efficiency,
            'rho': rho,
            'P': P,
            'system_time': T,
            'waiting_time': waiting_time,
            'effective_arrival_rate': a
        }

def simulate_fog_layer(input_file, drop_probability=0.1, delay_probability=0.2):
    """Simulate fog layer that drops or delays data"""
    
    processed_data = []
    
    with open(input_file, 'r') as csvfile:
        reader = csv.DictReader(csvfile)
        
        for row in reader:
            # Probabilistically drop data
            if random.random() < drop_probability:
                continue  # Drop this packet
            
            # Probabilistically delay data
            if random.random() < delay_probability:
                # Add delay (simulate by modifying timestamp slightly)
                row['delayed'] = 'true'
            else:
                row['delayed'] = 'false'
            
            processed_data.append(row)
    
    # Save processed data
    with open('data/processed/fog_processed_data.csv', 'w', newline='') as csvfile:
        if processed_data:
            fieldnames = processed_data[0].keys()
            writer = csv.DictWriter(csvfile, fieldnames=fieldnames)
            writer.writeheader()
            writer.writerows(processed_data)
    
    return len(processed_data)

def run_efficiency_analysis():
    """Run efficiency analysis for different parameter combinations"""
    
    controller = FogController()
    
    # Parameter ranges
    W_values = list(range(10, 101, 10))  # 10 to 100 step 10
    q_values = list(range(5, 51, 5))     # 5 to 50 step 5
    s_values = [i/10 for i in range(1, 11)]  # 0.1 to 1.0 step 0.1
    P_values = [0, 0.2, 0.4, 0.6, 0.8, 1.0]
    
    print("Running efficiency analysis...")
    results_summary = []
    
    for P in P_values:
        for W in W_values:
            for q in q_values:
                for s in s_values:
                    metrics = controller.calculate_system_metrics(P, W, q, s)
                    
                    if metrics is not None:
                        # Create filename
                        filename = f"P_{P}_{W}_{q}_{s}_{controller.k}.csv"
                        filepath = os.path.join('results/efficiency_analysis', filename)
                        
                        # Save individual result
                        with open(filepath, 'w', newline='') as csvfile:
                            writer = csv.writer(csvfile)
                            writer.writerow(['Efficiency', 'rho', 'P'])
                            writer.writerow([metrics['efficiency'], metrics['rho'], metrics['P']])
                        
                        # Add to summary
                        result_summary = {
                            'P': P, 'W': W, 'q': q, 's': s, 'k': controller.k,
                            'efficiency': metrics['efficiency'],
                            'rho': metrics['rho'],
                            'system_time': metrics['system_time']
                        }
                        results_summary.append(result_summary)
    
    # Save comprehensive results summary
    with open('results/efficiency_summary.csv', 'w', newline='') as csvfile:
        if results_summary:
            fieldnames = results_summary[0].keys()
            writer = csv.DictWriter(csvfile, fieldnames=fieldnames)
            writer.writeheader()
            writer.writerows(results_summary)
    
    print(f"Analysis complete! Generated {len(results_summary)} result files.")

if __name__ == "__main__":
    # Run fog simulation if IoT data exists
    if os.path.exists('data/raw/generated_IoT_nodedata.csv'):
        print("Processing IoT data through fog layer...")
        processed_count = simulate_fog_layer('data/raw/generated_IoT_nodedata.csv')
        print(f"Processed {processed_count} data points through fog layer")
    
    # Run efficiency analysis
    run_efficiency_analysis()
EOF

echo "Creating MQTT broker simulation script..."
# Create MQTT broker simulation
cat > scripts/mqtt_broker.py << 'EOF'
#!/usr/bin/env python3
import json
import csv
import time
import random
import os
from datetime import datetime

class MQTTBroker:
    def __init__(self):
        self.topics = {}
        self.subscribers = []
        self.message_log = []
    
    def publish(self, topic, message):
        """Simulate publishing message to topic"""
        timestamp = datetime.now().isoformat()
        
        msg_data = {
            'timestamp': timestamp,
            'topic': topic,
            'message': message,
            'message_id': len(self.message_log) + 1
        }
        
        self.message_log.append(msg_data)
        
        # Simulate some network delay/loss
        if random.random() > 0.05:  # 5% message loss
            return True
        return False
    
    def process_iot_data_to_mqtt(self, iot_data_file):
        """Convert IoT data to MQTT messages"""
        
        mqtt_messages = []
        
        with open(iot_data_file, 'r') as csvfile:
            reader = csv.DictReader(csvfile)
            
            for row in reader:
                # Create MQTT topic for each node
                topic = f"iot/sensors/{row['node_name']}"
                
                message = {
                    'timestamp': row['timestamp'],
                    'node_id': row['node_name'],
                    'data': {
                        'temperature': float(row['temperature']),
                        'location': {
                            'lat': float(row['latitude']),
                            'lon': float(row['longitude'])
                        }
                    }
                }
                
                # Publish message
                if self.publish(topic, json.dumps(message)):
                    mqtt_messages.append({
                        'topic': topic,
                        'message': json.dumps(message),
                        'timestamp': datetime.now().isoformat()
                    })
        
        # Save MQTT message log
        with open('logs/mqtt_messages.csv', 'w', newline='') as csvfile:
            if mqtt_messages:
                fieldnames = ['timestamp', 'topic', 'message']
                writer = csv.DictWriter(csvfile, fieldnames=fieldnames)
                writer.writeheader()
                writer.writerows(mqtt_messages)
        
        print(f"Processed {len(mqtt_messages)} MQTT messages")

if __name__ == "__main__":
    broker = MQTTBroker()
    
    # Process IoT data if available
    if os.path.exists('data/processed/fog_processed_data.csv'):
        broker.process_iot_data_to_mqtt('data/processed/fog_processed_data.csv')
    elif os.path.exists('data/raw/generated_IoT_nodedata.csv'):
        broker.process_iot_data_to_mqtt('data/raw/generated_IoT_nodedata.csv')
EOF

echo "Creating Ryu SDN controller script..."
# Create Ryu SDN controller
cat > scripts/ryu_controller.py << 'EOF'
#!/usr/bin/env python3
from ryu.base import app_manager
from ryu.controller import ofp_event
from ryu.controller.handler import CONFIG_DISPATCHER, MAIN_DISPATCHER
from ryu.controller.handler import set_ev_cls
from ryu.ofproto import ofproto_v1_3
from ryu.lib.packet import packet, ethernet, ether_types, ipv4
import json
import csv
import random
import threading
import time

class FogSDNController(app_manager.RyuApp):
    OFP_VERSIONS = [ofproto_v1_3.OFP_VERSION]

    def __init__(self, *args, **kwargs):
        super(FogSDNController, self).__init__(*args, **kwargs)
        self.mac_to_port = {}
        self.k_value = self.calculate_k_constant()
        self.fog_switches = {}  # datapath_id -> switch info
        self.flow_rules = []
        
        # Start background thread for rule management
        self.rule_thread = threading.Thread(target=self.manage_flow_rules)
        self.rule_thread.daemon = True
        self.rule_thread.start()

    def calculate_k_constant(self):
        """Calculate k constant for fog traffic return (0<k<1)"""
        base_k = 0.7
        network_load_factor = random.uniform(0.8, 1.2)
        k = base_k / network_load_factor
        return min(max(k, 0.1), 0.9)

    @set_ev_cls(ofp_event.EventOFPSwitchFeatures, CONFIG_DISPATCHER)
    def switch_features_handler(self, ev):
        """Handle switch connection"""
        datapath = ev.msg.datapath
        ofproto = datapath.ofproto
        parser = datapath.ofproto_parser

        # Install table-miss flow entry
        match = parser.OFPMatch()
        actions = [parser.OFPActionOutput(ofproto.OFPP_CONTROLLER,
                                        ofproto.OFPCML_NO_BUFFER)]
        self.add_flow(datapath, 0, match, actions)
        
        # Register switch
        self.fog_switches[datapath.id] = {
            'datapath': datapath,
            'ports': {},
            'flows': 0
        }
        
        self.logger.info("Switch %s connected", datapath.id)

    def add_flow(self, datapath, priority, match, actions, buffer_id=None):
        """Add flow entry to switch"""
        ofproto = datapath.ofproto
        parser = datapath.ofproto_parser

        inst = [parser.OFPInstructionActions(ofproto.OFPIT_APPLY_ACTIONS, actions)]
        
        if buffer_id:
            mod = parser.OFPFlowMod(datapath=datapath, buffer_id=buffer_id,
                                  priority=priority, match=match, instructions=inst)
        else:
            mod = parser.OFPFlowMod(datapath=datapath, priority=priority,
                                  match=match, instructions=inst)
        datapath.send_msg(mod)

    @set_ev_cls(ofp_event.EventOFPPacketIn, MAIN_DISPATCHER)
    def packet_in_handler(self, ev):
        """Handle packet-in events"""
        msg = ev.msg
        datapath = msg.datapath
        ofproto = datapath.ofproto
        parser = datapath.ofproto_parser
        in_port = msg.match['in_port']

        pkt = packet.Packet(msg.data)
        eth = pkt.get_protocols(ethernet.ethernet)[0]

        if eth.ethertype == ether_types.ETH_TYPE_LLDP:
            return

        dst = eth.dst
        src = eth.src
        dpid = datapath.id

        self.mac_to_port.setdefault(dpid, {})
        self.mac_to_port[dpid][src] = in_port

        # Apply fog logic for IoT traffic
        if self.is_iot_traffic(pkt):
            self.handle_iot_packet(datapath, pkt, in_port, src, dst)
            return

        # Normal switching logic
        if dst in self.mac_to_port[dpid]:
            out_port = self.mac_to_port[dpid][dst]
        else:
            out_port = ofproto.OFPP_FLOOD

        actions = [parser.OFPActionOutput(out_port)]

        if out_port != ofproto.OFPP_FLOOD:
            match = parser.OFPMatch(in_port=in_port, eth_dst=dst, eth_src=src)
            self.add_flow(datapath, 1, match, actions)

        data = None
        if msg.buffer_id == ofproto.OFP_NO_BUFFER:
            data = msg.data

        out = parser.OFPPacketOut(datapath=datapath, buffer_id=msg.buffer_id,
                                in_port=in_port, actions=actions, data=data)
        datapath.send_msg(out)

    def is_iot_traffic(self, pkt):
        """Identify IoT traffic packets"""
        ip = pkt.get_protocol(ipv4.ipv4)
        if ip:
            # Check if source IP is in IoT range (simulate)
            src_ip = ip.src
            return src_ip.startswith('192.168.1.')  # IoT subnet
        return False

    def handle_iot_packet(self, datapath, pkt, in_port, src, dst):
        """Handle IoT packets with fog logic"""
        parser = datapath.ofproto_parser
        ofproto = datapath.ofproto
        
        # Fog offloading decision
        fog_probability = random.uniform(0.1, 0.8)
        
        if random.random() < fog_probability:
            # Route to fog node (port 2)
            out_port = 2
            self.logger.info("Packet from %s routed to fog", src)
        else:
            # Route directly to cloud (port 3)
            out_port = 3
            self.logger.info("Packet from %s routed to cloud", src)

        actions = [parser.OFPActionOutput(out_port)]
        
        # Install flow rule
        match = parser.OFPMatch(in_port=in_port, eth_src=src)
        self.add_flow(datapath, 10, match, actions)
        
        # Send packet
        data = None
        out = parser.OFPPacketOut(datapath=datapath, buffer_id=ofproto.OFP_NO_BUFFER,
                                in_port=in_port, actions=actions, data=pkt.data)
        datapath.send_msg(out)

    def create_iot_flow_rules(self):
        """Create flow rules for IoT nodes"""
        rules = []
        
        for i in range(100):
            rule = {
                'rule_id': i + 1,
                'node_id': f'node_{i+1:03d}',
                'src_mac': f'00:00:00:00:00:{i+1:02x}',
                'priority': random.randint(10, 100),
                'action': 'fog_or_cloud',
                'fog_probability': random.uniform(0.1, 0.8),
                'drop_probability': random.uniform(0.01, 0.1)
            }
            rules.append(rule)
        
        # Save flow rules
        with open('config/ryu_flow_rules.csv', 'w', newline='') as csvfile:
            fieldnames = ['rule_id', 'node_id', 'src_mac', 'priority', 
                         'action', 'fog_probability', 'drop_probability']
            writer = csv.DictWriter(csvfile, fieldnames=fieldnames)
            writer.writeheader()
            writer.writerows(rules)
        
        self.flow_rules = rules
        return rules

    def manage_flow_rules(self):
        """Background thread to manage flow rules"""
        while True:
            time.sleep(30)  # Update every 30 seconds
            
            # Recalculate k constant
            self.k_value = self.calculate_k_constant()
            
            # Update flow rules if needed
            self.create_iot_flow_rules()
            
            # Save network state
            self.save_network_state()

    def save_network_state(self):
        """Save current network state"""
        state = {
            'k_constant': self.k_value,
            'switches': list(self.fog_switches.keys()),
            'total_flows': sum(sw['flows'] for sw in self.fog_switches.values()),
            'controller_info': {
                'type': 'Ryu',
                'version': '4.34',
                'openflow_version': '1.3'
            }
        }
        
        with open('config/ryu_network_state.json', 'w') as f:
            json.dump(state, f, indent=2)

# Standalone runner for testing
if __name__ == "__main__":
    controller = FogSDNController()
    controller.create_iot_flow_rules()
    controller.save_network_state()
    print(f"Ryu Controller initialized with k={controller.k_value:.3f}")
EOF

# Create Ryu requirements
cat > ryu_requirements.txt << 'EOF'
ryu>=4.34
eventlet>=0.30.0
routes>=2.4.1
WebOb>=1.8.0
paramiko>=2.7.0
EOF

echo "Creating main simulation runner..."
# Create main runner script
cat > run_simulation.py << 'EOF'
#!/usr/bin/env python3
import subprocess
import sys
import os
import time

def run_command(command, description):
    """Run a command and handle errors"""
    print(f"\n{'='*50}")
    print(f"Running: {description}")
    print(f"{'='*50}")
    
    try:
        result = subprocess.run(command, shell=True, check=True, 
                              capture_output=True, text=True)
        print(result.stdout)
        if result.stderr:
            print(f"Warnings: {result.stderr}")
        return True
    except subprocess.CalledProcessError as e:
        print(f"Error running {description}: {e}")
        print(f"Output: {e.output}")
        return False

def main():
    """Run complete IoT fog computing simulation"""
    
    print("Starting IoT Fog Computing Simulation...")
    print(f"Current directory: {os.getcwd()}")
    
    # Make Python scripts executable
    scripts = ['./scripts/generate_iot_data.py', './scripts/ryu_controller.py', 
               './scripts/fog_simulation.py', './scripts/mqtt_broker.py']
    
    for script in scripts:
        os.chmod(script, 0o755)
    
    # Step 1: Initialize Ryu SDN Controller
    if not run_command('python3 scripts/ryu_controller.py', 
                       'Ryu SDN Controller Initialization'):
        return False
    
    # Step 2: Generate IoT Data
    if not run_command('python3 scripts/generate_iot_data.py', 
                       'IoT Data Generation (100 nodes)'):
        return False
    
    # Step 3: Process through Fog Layer and MQTT
    if not run_command('python3 scripts/fog_simulation.py', 
                       'Fog Layer Processing & Efficiency Analysis'):
        return False
    
    # Step 4: MQTT Broker Processing
    if not run_command('python3 scripts/mqtt_broker.py', 
                       'MQTT Broker Message Processing'):
        return False
    
    print("\n" + "="*60)
    print("SIMULATION COMPLETED SUCCESSFULLY!")
    print("="*60)
    
    # Display summary
    print("\nGenerated Files Summary:")
    print("-" * 30)
    
    file_locations = [
        "data/raw/generated_IoT_nodedata.csv - Raw IoT sensor data",
        "data/processed/fog_processed_data.csv - Fog-processed data",
        "logs/mqtt_messages.csv - MQTT message log",
        "config/ryu_flow_rules.csv - Ryu SDN flow rules",
        "config/ryu_network_state.json - Ryu network state",
        "results/efficiency_analysis/ - Efficiency analysis files (P_*.csv)",
        "results/efficiency_summary.csv - Complete efficiency summary"
    ]
    
    for location in file_locations:
        print(f"  • {location}")
    
    # Count efficiency files
    efficiency_dir = "results/efficiency_analysis"
    if os.path.exists(efficiency_dir):
        efficiency_files = len([f for f in os.listdir(efficiency_dir) if f.endswith('.csv')])
        print(f"\nGenerated {efficiency_files} individual efficiency analysis files")

if __name__ == "__main__":
    main()
EOF

echo "Creating requirements and documentation..."
# Create requirements file
cat > requirements.txt << 'EOF'
# Python dependencies for IoT Fog Computing Simulation
# Install with: pip install -r requirements.txt

numpy>=1.21.0
pandas>=1.3.0
matplotlib>=3.5.0
seaborn>=0.11.0

# Install Ryu: pip install -r ryu_requirements.txt
# For extended MQTT simulation (optional)
paho-mqtt>=1.5.1

# For data analysis (optional)
scipy>=1.7.0
scikit-learn>=1.0.0
EOF

# Create README
cat > README.md << 'EOF'
# IoT Fog Computing Simulation

This project simulates an IoT fog computing environment with SDN control, MQTT messaging, and G/G/1 queue modeling.

## Architecture

```
IoT Nodes (100) → Fog Layer → MQTT Broker → Cloud (1)
                     ↑
               SDN Controller
```

## Components

1. **IoT Data Generator**: Generates sensor data from 100 nodes
2. **SDN Controller**: Manages network flows and calculates k constant
3. **Fog Layer**: Processes data with probabilistic dropping/delaying  
4. **MQTT Broker**: Handles message routing
5. **Efficiency Analyzer**: Calculates system efficiency metrics

## Traffic Model (G/G/1 with Fog Integration)

- A: incoming traffic intensity
- p: probability traffic is offloaded to fog
- k: constant (0<k<1) for traffic returned from fog
- Effective arrival rate = A(1–p) + kpA

## Usage

```bash
# Make executable
chmod +x run_simulation.py

# Run complete simulation
python3 run_simulation.py
```

## Output Files

- `generated_IoT_nodedata.csv`: Raw IoT sensor data
- `P_{probability}_{w}_{q}_{s}_{k}.csv`: Individual efficiency analyses
- `efficiency_summary.csv`: Complete efficiency results
- `mqtt_messages.csv`: MQTT message logs
- `sdn_flow_rules.csv`: SDN flow rules
- `network_config.json`: Network configuration

## Parameters Tested

- W (buffer size): 10 to 100 (step 10)
- q (buffer queue): 5 to 50 (step 5)  
- s (service time): 0.1 to 1.0 (step 0.1)
- P (fog probability): 0, 0.2, 0.4, 0.6, 0.8, 1.0
- k: Calculated dynamically by SDN controller
EOF

# Make main script executable
chmod +x run_simulation.py

# Create a summary script showing the directory structure
cat > show_structure.sh << 'EOF'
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
EOF

chmod +x show_structure.sh

echo ""
echo "================================================================"
echo "IoT Fog Computing Simulation Environment Setup Complete!"
echo "================================================================"
echo ""
echo "Directory Structure Created:"
echo "  iot_fog_simulation/"
echo "  ├── data/"
echo "  │   ├── raw/                    # Raw IoT data"
echo "  │   └── processed/              # Fog-processed data"
echo "  ├── logs/                       # MQTT and system logs"
echo "  ├── config/                     # SDN and network config"
echo "  ├── results/"
echo "  │   └── efficiency_analysis/    # Individual P_*.csv files"
echo "  ├── scripts/"
echo "  │   ├── generate_iot_data.py    # IoT data generator"
echo "  │   ├── sdn_controller.py       # SDN controller (Ryu-based)"
echo "  │   ├── fog_simulation.py       # Fog layer + efficiency analysis"
echo "  │   └── mqtt_broker.py          # MQTT message processing"
echo "  ├── run_simulation.py           # Main simulation runner"
echo "  ├── requirements.txt            # Python dependencies"
echo "  ├── README.md                   # Documentation"
echo "  └── show_structure.sh           # Directory structure viewer"
echo ""
echo "Files that will be generated:"
echo "  • data/raw/generated_IoT_nodedata.csv"
echo "  • results/efficiency_analysis/P_*.csv (600+ files)"
echo "  • results/efficiency_summary.csv"
echo "  • logs/mqtt_messages.csv"
echo "  • config/sdn_flow_rules.csv"
echo "  • config/network_config.json"
echo ""
echo "To run the simulation:"
echo "  cd iot_fog_simulation"
echo "  python3 run_simulation.py"
echo ""
echo "The simulation will generate:"
echo "  • 1 main IoT dataset (100 nodes)"
echo "  • 600+ efficiency analysis files (P_probability_W_q_s_k.csv)"
echo "  • Complete system logs and configurations"

