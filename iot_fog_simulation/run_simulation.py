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
