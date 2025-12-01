#!/usr/bin/env ruby

require "bundler/inline"
require "mkmf"
require "socket"

gemfile true do
  source "https://rubygems.org"

  gem "csv"
  gem "fileutils"
  gem "fog-aws"
  gem "open3"
  gem "yaml"
end

class EDHMS
  def ensure_targets(local:, remote:)
    unless Dir.exist? local
      FileUtils.mkdir_p local
    end

    unless aws.directories.get(remote)
      aws.directories.create(
        key: remote,
        location: "eu-west-1"
      )
    end

    @local = local
    @remote = remote
  end

  def aws
    credentials = YAML.load_file("credentials.yml")
    region = credentials["region"]
    aws_access_key_id = credentials["aws_access_key_id"]
    aws_secret_access_key = credentials["aws_secret_access_key"]

    @aws ||= Fog::Storage.new(
      provider: "AWS",
      region: region,
      aws_access_key_id: aws_access_key_id,
      aws_secret_access_key: aws_secret_access_key
    )
  end

  def retrieve_stats(time:)
    {
      hostname: hostname,
      timestamp: time.to_i,
      utc_time: time,
      cpu: cpu_usage,
      memory: ram_usage,
      gpu_cpu: gpu_usage.first,
      gpu_memory: gpu_usage.last,
      disk: disk_usage
    }
  end

  def cpu_usage
    out, _ = Open3.capture2("top -bn1 | grep Cpu")
    idle = out.match(/.*, *([0-9.]*) id.*/).captures.first

    sprintf("%0.2f", 100.0 - idle.to_f)
  end

  def nvidia_gpu?
    return @nvidia_gpu if defined? @nvidia_gpu

    @nvidia_gpu = !!find_executable("nvidia-smi")
  end

  def gpu_usage
    return [nil, nil] unless nvidia_gpu?

    out, _ = Open3.capture2("nvidia-smi --query-gpu=utilization.gpu,utilization.memory --format=csv,noheader,nounits")

    out.split(",").map(&:strip)
  end

  def ram_usage
    out, _ = Open3.capture2("free | grep Mem")
    total, used = out.match(/Mem: *([0-9]*) *([0-9]*)/).captures

    sprintf("%0.2f", used.to_f / total.to_f * 100.0)
  end

  def disk_usage
    out, _ = Open3.capture2("df / | grep /")
    out.match(/([0-9]*)\%/).captures.first
  end

  def hostname
    @hostname ||= Socket.gethostname
  end

  def store(stats)
    filename = "#{hostname}-#{stats[:utc_time].strftime("%Y-%m-%d")}.csv"
    csv = stats.values.to_csv

    File.open(File.join(@local, filename), "a") do |f|
      f.puts csv
    end

    remote_directory = aws.directories.get(@remote)

    if remote_file = remote_directory.files.get(filename)
      remote_file.body += csv
      remote_file.save
    else
      remote_directory.files.create(
        key: filename,
        body: csv
      )
    end
  end
end

Process.daemon(true)

edhms = EDHMS.new
edhms.ensure_targets(local: "./.edhms", remote: "edhms")

pid = Process.fork do
  while true do
    stats = edhms.retrieve_stats(time: Time.now.utc)
    edhms.store(stats)

    sleep 5
  end
end
