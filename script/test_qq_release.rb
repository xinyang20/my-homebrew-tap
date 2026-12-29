# frozen_string_literal: true
require_relative "../lib/tencent_source"

def download(version)
  "https://qqdl.gtimg.cn/qqfile/QQNTV2/9.9.38/release/abcd/QQ_#{version}.dmg"
end

def config(version)
  JSON.generate("macOS" => { "downloadUrl" => "#{download(version)}?temporary=1" })
end

def check(cdn, proxy, expected)
  responses = { "qq-web.cdn-go.cn" => cdn, "im.qq.com" => proxy }
  source = Object.new.extend(TencentSource)
  source.define_singleton_method(:request) do |*args|
    response = responses.fetch(URI(args.last).host)
    raise "Request failed" if response.nil?
    response
  end
  # Keep simulated failures out of Actions annotations.
  def source.warn(*) = nil
  def source.puts(*) = nil

  result = source.qq_release
  raise "Unexpected QQ release" unless expected && result == [expected, download(expected)]
rescue RuntimeError => e
  raise unless expected.nil? && e.message == "No valid QQ release"
end

old = "7.0.2_260924_01"
current = "7.0.6_261216_01"
check(config(old), config(current), current)
check(config(current), config(old), current)
check(config(current), config(current), current)
check(config("7.0.9_261216_01"), config("7.0.10_261216_01"), "7.0.10_261216_01")
check(config(current), config("7.0.6_261216_02"), "7.0.6_261216_02")
check(nil, config(current), current)
check(config(current), "not JSON", current)
check(config(current).sub("qqdl.gtimg.cn", "example.com"), config(old), old)
check("{}", nil, nil)
puts "QQ release checks passed"
