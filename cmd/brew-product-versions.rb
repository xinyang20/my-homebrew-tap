# frozen_string_literal: true
#:  * `product-versions` [`--offline`]:
#:    查看 TokenDog 和 Uttervia 的本地版本及 GitHub 正式版。
require "cask/caskroom"
require_relative "../lib/product_source"

abort "用法：brew product-versions [--offline]" unless ARGV.empty? || ARGV == ["--offline"]
failed = false
ProductSource::APPS.each do |token, (name, *)|
  file = File.expand_path("../Casks/#{token}.rb", __dir__)
  tap = File.read(file)[/^  version "([^"]+)"/, 1] if File.file?(file)
  plist = "/Applications/#{name}.app/Contents/Info.plist"
  local, _, status = Open3.capture3("/usr/bin/plutil", "-extract", "CFBundleShortVersionString", "raw", "-o", "-", plist)
  puts name
  puts "  应用包版本       #{status.success? ? local.strip : '未查到'}"
  puts "  Homebrew 登记    #{Cask::Caskroom.cask_installed_version(token) || '未查到'}"
  puts "  本地 Tap 版本    #{tap || '未查到'}"
  next if ARGV.include?("--offline")

  begin
    puts "  GitHub 正式版    #{ProductSource.release(token).first}"
  rescue StandardError => e
    puts "  GitHub 正式版    无法确认 (#{e.class})"
    failed = true
  end
end
exit 1 if failed
