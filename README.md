# EEG Preprocessing and Artifact Removal

This repository contains MATLAB scripts for preprocessing EEG signals, specifically for BCI (Brain-Computer Interface) motor imagery experiments. It also includes third-party code for ICA-based artifact removal.

## Project Structure

- `scriptPreprocess.m`: Main script to select EEG channels, preprocess the data, and visualize results.
- `preprocess_BCI_online.m`: Function to filter EEG signals, remove artifacts, and segment data in real time.
- `reconstruct_signal_from_cell.m`: Function to reconstruct the continuous EEG signal from overlapping windows.
- `FastICA_25/`: Third-party library for Independent Component Analysis (ICA), downloaded from [aludnam/MATLAB/FastICA_25](https://github.com/aludnam/MATLAB/tree/020b5cb02cc843e09a0ed689589382f18cce5e6d/FastICA_25). This code is not original to this repository. Please refer to the original repository for license and authorship.

## About the Code

### Main Workflow (`scriptPreprocess.m`)

1. **Channel Selection**: Selects relevant EEG channels for motor imagery analysis (motor, parietal, and frontal regions).
2. **Data Extraction**: Extracts EEG data and interference (artifact) channels from the loaded dataset.
3. **Filtering**: Applies a bandpass filter (default 8–30 Hz) to focus on sensorimotor rhythms.
4. **Artifact Removal**: Uses the `preprocess_BCI_online` function to remove artifacts from the EEG using reference channels.
5. **Signal Reconstruction**: Reconstructs the cleaned EEG signal from overlapping windows using `reconstruct_signal_from_cell`.
6. **Visualization**: Plots the original, cleaned, and interference signals for comparison.

### Functions

- **preprocess_BCI_online.m**: Implements real-time preprocessing, including bandpass filtering and windowed artifact removal. Designed for BCI applications.
- **reconstruct_signal_from_cell.m**: Reconstructs a continuous signal from overlapping windows, averaging overlapping regions.

## Third-Party Code

The folder `FastICA_25/` contains code from the [aludnam/MATLAB](https://github.com/aludnam/MATLAB) repository (commit 020b5cb02cc843e09a0ed689589382f18cce5e6d). This code is included for convenience and is not maintained by the authors of this repository. Please check the original repository for updates, license, and usage terms.

## How to Use

1. Place your EEG data files in the project directory.
2. Adjust channel selections and parameters in `scriptPreprocess.m` as needed for your dataset.
3. Run `scriptPreprocess.m` in MATLAB.

## License

- The code in `FastICA_25/` is subject to its original license and authorship.
- The rest of the code in this repository is provided for academic and research purposes.

## Contact

For questions or suggestions, please open an issue or contact the repository maintainer.
