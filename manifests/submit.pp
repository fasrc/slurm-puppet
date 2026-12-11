# slurm::submit includes everything needed for submit hosts
class slurm::submit {
  include slurm::common

  $slurm_version = $slurm::common::slurm_version
  $slurm_user    = $slurm::common::slurm_user
  $slurm_group   = $slurm::common::slurm_group
  $conf_server   = $slurm::common::conf_server
  
  ensure_packages('slurm-sackd', {'ensure' => $slurm_version})

  file { '/usr/local/bin/watch':
    source  => 'puppet:///modules/slurm/watch',
    owner   => 'root',
    group   => 'root',
    mode    => '0755',
  }
}
