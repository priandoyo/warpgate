FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       openssh-server \
       sudo \
       iproute2 \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --create-home --shell /bin/bash demo \
    && echo 'demo:WorkshopDemo123!' | chpasswd \
    && usermod -aG sudo demo \
    && printf 'demo ALL=(ALL) NOPASSWD:ALL\n' \
       > /etc/sudoers.d/demo \
    && chmod 0440 /etc/sudoers.d/demo \
    && mkdir -p /run/sshd

COPY sshd_config /etc/ssh/sshd_config

RUN ssh-keygen -A

EXPOSE 22

CMD ["/usr/sbin/sshd", "-D", "-e"]
