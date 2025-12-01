# Edge Device Hardware Management System

This script can be run on a Linux host with an optional nVidia GPU card.

Point in time statistics are collected for the following metrics:

- CPU usage as a percentage
- Memory usage as a percentage
- Disk usage of the root disk as a percentage
- GPU usage, for both the CPU and memory, both as percentages

The metrics are written out to a JSON file which is saved both locally and to an AWS bucket.

### Prerequisites

This is a Ruby script, so a recent version of Ruby is required.
It has been developed against Ruby 3.4

### Installation

- Clone the repository
- Create a `credentials.yml` file, using `credentials-example.yml` as a starting point
- Ensure that your AWS credentials are stored in the `credentials.yml` file
- Run the Ruby script

The script installs its dependencies at startup, and sets up storage locations both locally and in AWS.
It stores the stats data as a CSV delimited line for each run.
Each line includes:

- hostname
- epoch time in seconds
- UTC timestamp
- CPU usage percentage
- memory usage percentage
- GPU CPU usage percentage
- GPU memory usage percentage
- root disk usage percentage

### Stopping the script

There's no built in way to stop the script, it forks to the background to keep working in an infinite loop.

To stop it, find the PID with:

```bash
ps aux | grep edhms
```

Then gracefully kill it with:

```bash
kill -HUP <PID from previous command>
```

