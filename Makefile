SHELL := /bin/bash

pv := $(shell python -c 'import sys; print(f"python{sys.version_info.major}.{sys.version_info.minor}")')

dir := $(shell pwd)
dir_venv := $(dir)/venv
dir_socketlib := $(dir)/socket_lib
dir_priv_key := $(dir)/rsa_priv_key
dir_pub_key := $(dir)/rsa_pub_key
dir_trans_key := $(dir)/trans_key

venv_pip := $(dir_venv)/bin/pip
venv_py := $(dir_venv)/bin/python

host_name := $(shell hostname)

set_env: set_venv gen_service_script gen_transkey gen_rsa

gen_service_script:
	@echo Generating service script...
	@$(venv_py) $(dir_socketlib)/__init__.py gen_script_null
	@$(venv_py) $(dir_socketlib)/__init__.py gen_script_dash
	@$(venv_py) $(dir_socketlib)/__init__.py gen_script_hv

set_venv:
ifneq ($(wildcard $(dir_venv)),)
	@echo Use the existing venv
else
	@echo Setting new venv
	@python -m venv $(dir_venv)
	@source ./venv/bin/activate
	@$(venv_pip) install -r $(dir_socketlib)/pip_req.txt
	@echo $(dir_socketlib) > $(dir_venv)/lib/$(pv)/site-packages/venv.pth
endif

gen_transkey: set_venv
ifneq ($(wildcard $(dir_trans_key)),)
	@echo Use existing trans key
else
	@echo gen trans key
	@$(venv_py) $(dir_socketlib)/__init__.py gen_transkey_null
endif

gen_rsa: set_venv
ifneq ($(wildcard $(dir_priv_key)),)
	@echo Use existing rsa priv key
else
	@echo gen rsa key pair
	@$(venv_py) $(dir_socketlib)/__init__.py gen_rsa_null
endif

gen_compressed_json:
	@echo Generating log json...
	@$(venv_py) $(dir_socketlib)/__init__.py gen_compressed_/mnt/usbshare/H_compressed/video

auth_server: set_venv gen_rsa gen_transkey gen_service_script
	@echo Init auth_server...
	@$(venv_py) $(dir_socketlib)/__init__.py init_server_auth

# auth_client: set_venv gen_rsa gen_service_script
# 	@echo Init auth_client...
# 	@$(venv_py) $(dir_socketlib)/__init__.py init_client_auth

trans_client: set_venv gen_rsa gen_service_script
	@echo Init trans_client...
	@$(venv_py) $(dir_socketlib)/__init__.py init_client_trans

dash_server: set_venv
	@$(venv_py) -m uvicorn socket_lib.server.dash_server:app --host 0.0.0.0 --port 3002

video_server: set_venv gen_compressed_json
	@$(venv_py) -m uvicorn socket_lib.server.video_server:app --host 0.0.0.0 --port 9999

trans_client: set_venv gen_rsa gen_service_script
	@echo Init trans_client...
	@$(venv_py) $(dir_socketlib)/init.py init_client_trans

