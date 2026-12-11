# slurm::submit includes everything needed for submit hosts
class slurm::submit {
  include slurm::common

  $slurm_version = $slurm::common::slurm_version
  $slurm_user    = $slurm::common::slurm_user
  $slurm_group   = $slurm::common::slurm_group
  $conf_server   = $slurm::common::conf_server
  
  ensure_packages('slurm-sackd', {'ensure' => $slurm_version})

  systemd::dropin_file { '10-sackd-slurm-user.conf':
    unit    => 'sackd.service',
    content => template('slurm/slurm-user-dropin.erb'),
  }
  
  systemd::dropin_file { '10-sackd-configless.conf':
    unit    => 'sackd.service',
    content => template('slurm/sackd-configless.conf.erb'),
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
