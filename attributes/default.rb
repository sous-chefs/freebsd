#
# Cookbook:: freebsd
# Attributes:: default
#
# Copyright:: 2014-2016, Onddo Labs, SL.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
# http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

default['freebsd']['compiletime_portsnap'] = false

default['freebsd']['ports']['repository'] = 'https://git.FreeBSD.org/ports.git'
default['freebsd']['ports']['revision'] = 'main'
default['freebsd']['ports']['destination'] = '/usr/ports'
default['freebsd']['ports']['depth'] = nil
default['freebsd']['ports']['allow_destructive_update'] = false
