import numpy as np
import pandas as pd
import matplotlib.pyplot as plt

df = pd.read_csv("efficiency_summary.csv")

plt.figure(figsize=(8,6))

# Pick representative rho values
target_rhos = [0.1, 0.5, 0.9, 0.99]

for target in target_rhos:
    # Find the closest rho values in the dataset
    closest_rho = df.iloc[(df["rho"]-target).abs().argsort()[:1]]["rho"].values[0]
    subset = df[df["rho"] == closest_rho].sort_values("P")
    
    if not subset.empty:
        plt.plot(subset["P"], subset["efficiency"], linewidth=2, label=f"ρ ≈ {closest_rho:.2f}")

plt.xlabel("$p$")
plt.ylabel("$E(p)$")
plt.title("Efficiency vs p for selected ρ values")
plt.grid(True, which="both", color="green", linestyle="-", linewidth=0.5)
plt.legend()
plt.show()
