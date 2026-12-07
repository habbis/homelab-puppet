# @summary Installs and configures salt-minion. Use via the main `salt` class.
#
# @api private
class salt::minion {
  $config = {
    'master' => $salt::master_address,
    'id'     => $salt::minion_id,
  } + $salt::minion_config

  package { 'salt-minion':
    ensure => $salt::package_ensure,
  }

  file { '/etc/salt/minion.d':
    ensure  => directory,
    owner   => 'root',
    group   => 'root',
    mode    => '0755',
    require => Package['salt-minion'],
  }

  # JSON is valid YAML, so Salt reads this drop-in as normal config.
  file { '/etc/salt/minion.d/puppet.conf':
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    content => "# Managed by Puppet\n${to_json($config)}\n",
    notify  => Service['salt-minion'],
  }

  file { '/etc/salt/minion_id':
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    content => "${salt::minion_id}\n",
    require => Package['salt-minion'],
    notify  => Service['salt-minion'],
  }

  service { 'salt-minion':
    ensure => $salt::service_ensure,
    enable => $salt::service_enable,
  }
}
