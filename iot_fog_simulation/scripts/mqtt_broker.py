#!/usr/bin/env python3
import json
import csv
import time
import random
from datetime import datetime
import os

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
