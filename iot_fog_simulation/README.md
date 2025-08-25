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
