Vagrant.configure("2") do |config|
	# Machine 1: Server
	config.vm.define "aachfennS" do |server|
	  server.vm.box = "ubuntu/focal64" # Use the latest stable Ubuntu LTS
	  server.vm.hostname = "aachfennS"
	  server.vm.network "private_network", ip: "192.168.56.110"
	  server.vm.provider "virtualbox" do |vb|
		vb.memory = 512
		vb.cpus = 1
	  end
	  server.vm.provision "shell", inline: <<-SHELL
		# Install OpenSSH server
		apt-get update
		apt-get install -y openssh-server
		# Set up SSH access without a password
		mkdir -p /home/vagrant/.ssh
		echo "your-public-ssh-key-here" >> /home/vagrant/.ssh/authorized_keys
		chmod 600 /home/vagrant/.ssh/authorized_keys
	  SHELL
	end
  
	# Machine 2: ServerWorker
	config.vm.define "aachfennSW" do |worker|
	  worker.vm.box = "ubuntu/focal64"
	  worker.vm.hostname = "aachfennSW"
	  worker.vm.network "private_network", ip: "192.168.56.111"
	  worker.vm.provider "virtualbox" do |vb|
		vb.memory = 512
		vb.cpus = 1
	  end
	  worker.vm.provision "shell", inline: <<-SHELL
		# Install OpenSSH server
		apt-get update
		apt-get install -y openssh-server
		# Set up SSH access without a password
		mkdir -p /home/vagrant/.ssh
		echo "your-public-ssh-key-here" >> /home/vagrant/.ssh/authorized_keys
		chmod 600 /home/vagrant/.ssh/authorized_keys
	  SHELL
	end
  end
  