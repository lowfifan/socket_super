SHELL := /bin/bash

pv := $(shell python -c 'import sys; print(f"python{sys.version_info.major}.{sys.version_info.minor}")')

dir := $(shell pwd)
dir_venv := $(dir)/venv
dir_socketlib := $(dir)/socket_lib
dir_priv_key := $(dir)/rsa_priv_key
dir_pub_key := $(dir)/rsa_pub_key
dir_trans_key := $(dir)/trans_key

mnt_usbshare := /mnt/usbshare
home_usbshare := /home/ycheng/usbshare

log_dir := H_compressed/log
video_orin_dir := H
video_orin_dir_local := /home/ycheng/Downloads/H
video_cvt_dir := H_compressed/video

movie_cvt_dir := movie/
movie_raw_dir := movie/movie_raw/
movie_log_dir := movie/log/

venv_pip := $(dir_venv)/bin/pip
venv_py := $(dir_venv)/bin/python

host_name := $(shell hostname)

gen_service_script:
	@echo Generating service script...
	@$(venv_py) $(dir_socketlib)/__init__.py gen_script null
	@$(venv_py) $(dir_socketlib)/__init__.py gen_script dash
	@$(venv_py) $(dir_socketlib)/__init__.py gen_script hv
	@$(venv_py) $(dir_socketlib)/__init__.py gen_script hv_high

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

##########################
# static method
gen_transkey: set_venv
ifneq ($(wildcard $(dir_trans_key)),)
	@echo Use existing trans key
else
	@echo gen trans key
	@$(venv_py) $(dir_socketlib)/__init__.py gen_transkey null
endif

gen_rsa: set_venv
ifneq ($(wildcard $(dir_priv_key)),)
	@echo Use existing rsa priv key
else
	@echo gen rsa key pair
	@$(venv_py) $(dir_socketlib)/__init__.py gen_rsa null
endif

gen_compressed_json:
	@echo Generating log json...
	@$(venv_py) $(dir_socketlib)/__init__.py gen_compressed $(mnt_usbshare)/$(log_dir)

gen_compressed_json_high:
	@echo Generating log json...
	@$(venv_py) $(dir_socketlib)/__init__.py gen_compressed $(home_usbshare)/$(log_dir)

remove_time_file:
	@echo Removing time files...
	@$(venv_py) $(dir_socketlib)/__init__.py remove_time hv

##########################
# handle file in nas
search_all: set_venv
	@echo Searching all files...
	@$(venv_py) $(dir_socketlib)/__init__.py gen_search $(mnt_usbshare)/$(video_orin_dir) hv

remove_repeat: set_venv remove_time_file search_all gen_compressed_json
	@echo Removing repeat files...
	@$(venv_py) $(dir_socketlib)/__init__.py remove_repeat $(log_dir) hv

run_host: set_venv search_all gen_compressed_json
	@echo Run host
	@$(venv_py) $(dir_socketlib)/__init__.py gen_video $(mnt_usbshare)/$(video_cvt_dir) $(mnt_usbshare)/$(log_dir) hv 0 4 False

##########################
# handle file in local
search_all_local: set_venv
	@echo Searching all files...
	@$(venv_py) $(dir_socketlib)/__init__.py gen_search $(video_orin_dir_local) hv

remove_repeat_local: set_venv remove_time_file search_all_local gen_compressed_json
	@echo Removing repeat files...
	@$(venv_py) $(dir_socketlib)/__init__.py remove_repeat $(mnt_usbshare)/$(log_dir) hv

run_host_local: set_venv remove_time_file search_all_local gen_compressed_json
	@echo Run host
	@$(venv_py) $(dir_socketlib)/__init__.py gen_video $(mnt_usbshare)/$(video_cvt_dir) $(mnt_usbshare)/$(log_dir) hv 2 4 False

##########################
# handle movie
remove_time_file_mv:
	@echo Removing time files...
	@$(venv_py) $(dir_socketlib)/__init__.py remove_time mv

gen_compressed_json_mv:
	@echo Generating log json...
	@$(venv_py) $(dir_socketlib)/__init__.py gen_compressed $(mnt_usbshare)/$(movie_log_dir)

search_all_mv: set_venv
	@echo Searching all files...
	@$(venv_py) $(dir_socketlib)/__init__.py gen_search $(mnt_usbshare)/$(movie_raw_dir) mv

remove_repeat_mv: set_venv remove_time_file_mv search_all_mv gen_compressed_json_mv
	@echo Removing repeat files...
	@$(venv_py) $(dir_socketlib)/__init__.py remove_repeat $(mnt_usbshare)/$(movie_log_dir) mv

run_host_mv: set_venv remove_time_file_mv search_all_mv gen_compressed_json_mv
	@echo Generating convert movie...
	@$(venv_py) $(dir_socketlib)/__init__.py gen_video $(mnt_usbshare)/$(movie_cvt_dir) $(mnt_usbshare)/$(movie_log_dir) mv 2 4 False

##########################
# server
auth_server: set_venv gen_rsa gen_transkey gen_service script
	@echo Init auth_server...
	@$(venv_py) $(dir_socketlib)/__init__.py init_server auth

dash_server: set_venv
	@$(venv_py) -m uvicorn socket_lib.server.dash_server:app --host 127.0.0.1 --port 9998

video_server: set_venv gen_compressed_json
	@$(venv_py) $(dir_socketlib)/server/video_server.py $(mnt_usbshare)/$(video_cvt_dir) $(mnt_usbshare)/$(log_dir)

video_server_high: set_venv gen_compressed_json_high
	@$(venv_py) $(dir_socketlib)/server/video_server.py $(home_usbshare)/$(video_cvt_dir) $(home_usbshare)/$(log_dir)

# auth_client: set_venv gen_rsa gen_service_script
# 	@echo Init auth_client...
# 	@$(venv_py) $(dir_socketlib)/__init__.py init_client auth

##########################
# client
trans_client: set_venv gen_rsa gen_service_script
	@echo Init trans_client...
	@$(venv_py) $(dir_socketlib)/__init__.py init_client trans

