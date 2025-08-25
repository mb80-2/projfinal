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

def generate_iot_data(num_nodes=100, duration_minutes=30):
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
