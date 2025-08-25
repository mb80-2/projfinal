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
