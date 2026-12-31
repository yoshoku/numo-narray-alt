# frozen_string_literal: true

require 'bundler/gem_tasks'

task :doc do
  root = 'ext/numo/narray/narray.cpp'
  sources = [root] + FileList['ext/numo/narray/**/*.cpp', 'lib/numo/narray/*.rb'].exclude(root)
  sh 'yard', 'doc', '-o', 'yard', '-m', 'markdown', '-r', 'README.md', *sources
end

task :'clang-format' do
  sources = FileList['ext/numo/narray/**/*.{cpp,h}']
  sh 'clang-format', '--style=file', '--Werror', '--dry-run', *sources
end

require 'ruby_memcheck' if ENV['BUNDLE_WITH'] == 'memcheck'
require 'rake/testtask'

if ENV['BUNDLE_WITH'] == 'memcheck'
  test_config = lambda do |t|
    t.libs << 'test'
    t.libs << 'lib'
    t.test_files = FileList['test/**/test_*.rb']
  end
  Rake::TestTask.new(test: :compile, &test_config)
  namespace :test do
    RubyMemcheck::TestTask.new(valgrind: :compile, &test_config)
  end
else
  Rake::TestTask.new(:test) do |t|
    t.libs << 'test'
    t.libs << 'lib'
    t.test_files = FileList['test/**/test_*.rb']
  end
end

require 'rake/extensiontask'

GEMSPEC = Gem::Specification.load('numo-narray-alt.gemspec')

Rake::ExtensionTask.new('numo/narray', GEMSPEC) do |ext|
  ext.ext_dir = 'ext/numo/narray'
  ext.lib_dir = 'lib/numo/narray'
end

task default: %i[clobber compile test]
