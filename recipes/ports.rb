return unless platform?('freebsd')

ports = node['freebsd']['ports']

package 'git'

git ports['destination'] do
  repository ports['repository']
  revision ports['revision']
  depth ports['depth'] if ports['depth']
  only_if { ports['allow_destructive_update'] == true || FreebsdPortsCheckout.verify!(ports['destination'], ports['repository'], ports['revision']) }
  action :sync
end
