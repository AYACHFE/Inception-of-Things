Vagrant.configure("2") do |config|
	# Machine 1: Server (controller mode)
	config.vm.define "aachfennS" do |server|
		server.vm.box = "ubuntu/jammy64"
		server.vm.hostname = "aachfennS"
		server.vm.network "private_network", ip: "192.168.56.110"
		server.vm.provider "virtualbox" do |vb|
		vb.memory = 1028
		vb.cpus = 1
		end
		server.vm.provision "shell", inline: <<-SHELL
		apt-get update
		apt-get install -y curl openssh-server

		# Detect the private network interface (e.g. enp0s8 on ubuntu/jammy64)
		IFACE=$(ip -o -4 addr show | awk '/192.168.56.110/ {print $2}')

		# Install K3s in server (controller) mode
		curl -sfL https://get.k3s.io | K3S_KUBECONFIG_MODE="644" \
			INSTALL_K3S_EXEC="server --node-ip=192.168.56.110 --flannel-iface=${IFACE}" sh -

		# Share the node token with the worker via /vagrant
		cp /var/lib/rancher/k3s/server/node-token /vagrant/node-token
		SHELL
	end

	# Machine 2: ServerWorker (agent mode)
	config.vm.define "aachfennSW" do |worker|
	  worker.vm.box = "ubuntu/jammy64"
	  worker.vm.hostname = "aachfennSW"
	  worker.vm.network "private_network", ip: "192.168.56.111"
	  worker.vm.provider "virtualbox" do |vb|
		vb.memory = 512
		vb.cpus = 1
	  end
	  worker.vm.provision "shell", inline: <<-SHELL
		apt-get update
		apt-get install -y curl openssh-server

		# Detect the private network interface
		IFACE=$(ip -o -4 addr show | awk '/192.168.56.111/ {print $2}')

		# Install K3s in agent (worker) mode
		curl -sfL https://get.k3s.io | \
			K3S_URL="https://192.168.56.110:6443" \
			K3S_TOKEN="$(cat /vagrant/node-token)" \
			INSTALL_K3S_EXEC="agent --node-ip=192.168.56.111 --flannel-iface=${IFACE}" sh -
		SHELL
	end
end