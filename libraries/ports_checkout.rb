require 'open3'

module FreebsdPortsCheckout
  def self.verify!(destination, repository, revision)
    return true unless File.exist?(File.join(destination, '.git'))

    git = lambda do |*args|
      stdout, _, status = Open3.capture3('git', '--no-optional-locks', '-C', destination, *args)
      raise "Cannot verify ports checkout at #{destination} (git #{args.first} failed)" unless status.success?
      stdout.chomp
    end

    unless git.call('config', '--get-all', 'remote.origin.url').lines.map(&:chomp) == [repository]
      raise "Ports checkout at #{destination} has a different origin"
    end
    unless git.call('status', '--porcelain', '--untracked-files=all', '--ignore-submodules=none').empty?
      raise "Ports checkout at #{destination} has uncommitted changes"
    end

    git.call('check-ref-format', "refs/heads/#{revision}")
    return true if Chef::Config[:why_run]

    # Fetch objects without moving local branches or remote-tracking refs.
    git.call('fetch', '--no-tags', '--refmap=', '--', 'origin', revision)
    target = git.call('rev-parse', '--verify', 'FETCH_HEAD^{commit}')
    protected_refs = ['HEAD']
    branch = "refs/heads/#{revision}"
    protected_refs << branch if git.call('for-each-ref', '--format=%(refname)', branch).lines.map(&:chomp).include?(branch)
    protected_refs.each do |ref|
      next if git.call('rev-list', '--max-count=1', ref, '--not', target, '--').empty?
      raise "Updating ports at #{destination} would discard commits from #{ref}"
    end
    true
  end
end
