require 'spec_helper'

describe 'freebsd::ports' do
  let(:runner) { ChefSpec::SoloRunner.new(platform: 'freebsd', version: '12') }
  let(:chef_run) { runner.converge(described_recipe) }

  it 'installs Git and follows the official main branch' do
    expect(chef_run).to install_package('git')
    expect(chef_run).to sync_git('/usr/ports').with(repository: 'https://git.FreeBSD.org/ports.git', revision: 'main', depth: nil)
  end

  it 'accepts a mirror, quarterly branch, alternate tree and shallow history' do
    runner.node.override['freebsd']['ports'] = {
      'repository' => 'file:///mirror/ports.git',
      'revision' => '2026Q4',
      'destination' => '/srv/ports',
      'depth' => 1,
    }
    expect(chef_run).to sync_git('/srv/ports').with(repository: 'file:///mirror/ports.git', revision: '2026Q4', depth: 1)
  end

  context 'with a local checkout' do
    around do |example|
      Dir.mktmpdir do |root|
        @source = File.join(root, 'upstream')
        @tree = File.join(root, 'ports')
        git('init', '--initial-branch=main', @source)
        git('-C', @source, 'commit', '--allow-empty', '-m', 'initial')
        git('clone', @source, @tree)
        runner.node.override['freebsd']['ports']['repository'] = @source
        runner.node.override['freebsd']['ports']['destination'] = @tree
        example.run
      end
    end

    def git(*args)
      output, status = Open3.capture2e('git', '-c', 'user.name=ChefSpec', '-c', 'user.email=chef@example.invalid',
                                       '-c', 'commit.gpgsign=false', *args)
      raise output unless status.success?
    end

    def verify_checkout
      chef_run.git(@tree).only_if.all? { |guard| guard.block.call }
    end

    it 'leaves FETCH_HEAD untouched in why-run mode' do
      git('-C', @source, 'commit', '--allow-empty', '-m', 'upstream')
      fetch_head = File.join(@tree, '.git', 'FETCH_HEAD')
      File.write(fetch_head, 'previous fetch')
      allow(Chef::Config).to receive(:[]).and_call_original
      allow(Chef::Config).to receive(:[]).with(:why_run).and_return(true)
      expect(verify_checkout).to be(true)
      expect(File.read(fetch_head)).to eq('previous fetch')
    end

    it 'accepts a clean checkout behind its upstream branch' do
      git('-C', @source, 'commit', '--allow-empty', '-m', 'upstream')
      expect(verify_checkout).to be(true)
    end

    it 'refuses untracked work' do
      File.write(File.join(@tree, 'local.mk'), 'SAVE=yes')
      expect { verify_checkout }.to raise_error(/uncommitted changes/)
    end

    it 'refuses staged changes' do
      File.write(File.join(@tree, 'Makefile'), 'SAVE=yes')
      git('-C', @tree, 'add', 'Makefile')
      expect { verify_checkout }.to raise_error(/uncommitted changes/)
    end

    it 'refuses local commits that diverge from upstream' do
      git('-C', @tree, 'commit', '--allow-empty', '-m', 'local work')
      git('-C', @source, 'commit', '--allow-empty', '-m', 'upstream work')
      expect { verify_checkout }.to raise_error(/discard commits from HEAD/)
    end

    it 'protects commits on an inactive target branch' do
      git('-C', @tree, 'switch', '-c', 'quarterly')
      git('-C', @tree, 'commit', '--allow-empty', '-m', 'local work')
      git('-C', @tree, 'switch', 'main')
      git('-C', @source, 'branch', 'quarterly')
      runner.node.override['freebsd']['ports']['revision'] = 'quarterly'
      expect { verify_checkout }.to raise_error(%r{discard commits from refs/heads/quarterly})
    end

    it 'refuses a checkout pointing at a different origin' do
      git('-C', @tree, 'remote', 'set-url', 'origin', @tree)
      expect { verify_checkout }.to raise_error(/different origin/)
    end

    it 'allows explicit authorisation to replace an existing checkout' do
      git('-C', @tree, 'remote', 'set-url', 'origin', @tree)
      runner.node.override['freebsd']['ports']['allow_destructive_update'] = true
      expect(verify_checkout).to be(true)
    end
  end
end
