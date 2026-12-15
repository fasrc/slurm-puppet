# slurm::submit includes everything needed for submit hosts
class slurm::submit (
  String  $service_name         = 'sackd',
  String  $service_ensure       = 'running',
  Boolean $service_enable       = true,
){
  include slurm::common

  $slurm_version = $slurm::common::slurm_version
  $slurm_user    = $slurm::common::slurm_user
  $slurm_group   = $slurm::common::slurm_group
  $conf_server   = $slurm::common::conf_server
  
  ensure_packages('slurm-sackd', {'ensure' => $slurm_version})

  file { '/etc/slurm/slurm.conf':
    ensure => 'absent',
    target => '/slurm/etc/slurm/slurm.conf',
  }

  file { '/etc/slurm/topology.conf':
    ensure => 'absent',
    target => '/slurm/etc/slurm/topology.conf',
  }

  systemd::dropin_file { '10-sackd-slurm-user.conf':
    unit    => 'sackd.service',
    content => template('slurm/slurm-user-dropin.erb'),
  }
  
  systemd::dropin_file { '10-sackd-configless.conf':
    unit    => 'sackd.service',
    content => template('slurm/sackd-configless.conf.erb'),
  }

  file { '/usr/local/sbin/slurm_restart':
    content => template('slurm/slurm_restart.erb'),
    owner   => 'root',
    group   => 'root',
    mode    => '0755',
  }
  
  service { 'sackd':
    ensure  => $service_ensure,
    name    => $service_name,
    enable  => $service_enable,
    require => [
      Package['slurm-sackd'],
      Service['munge'],
      Systemd::Dropin_file['10-sackd-configless.conf'],
      User[$slurm_user],
      Group[$slurm_group],
    ],
  }

  file { '/usr/local/bin/watch':
    source  => 'puppet:///modules/slurm/watch',
    owner   => 'root',
    group   => 'root',
    mode    => '0755',
  }
}
