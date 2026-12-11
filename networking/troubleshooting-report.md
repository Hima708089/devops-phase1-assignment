# Network Troubleshooting Report

**Scenario:** the server is reachable, but the website is not.
**Lab note:** client and server are the same laptop. I created the fault on purpose.
**Limitation:** no SSH server was listening on port 22, so SSH access from the scenario was not tested.

## Fault
`sudo iptables -I INPUT -p tcp --dport 443 -j DROP`

## Evidence
| Check | Result |
| --- | --- |
| `curl -sk -m 5 https://192.168.29.79/` | Timed out (exit 28) |
| `tcpdump` | Same SYN seen 5 times, no reply |
| `iptables -L INPUT -n -v` | DROP rule on port 443, 5 packets |

## Root cause
A firewall rule was dropping incoming traffic on port 443. Requests reached the machine but got no answer.

## Fix and verification
`sudo iptables -D INPUT -p tcp --dport 443 -j DROP`
Afterwards, requests by IP and by domain both returned 200.

## How to isolate each cause
| Layer | Test | Sign of a problem |
| --- | --- | --- |
| DNS | `getent hosts DOMAIN` | wrong or no IP |
| Routing | `ip route`, `ping` | no route or gateway |
| Firewall | `tcpdump`, `iptables -L -n -v` | SYN with no reply, drop counter rises |
| Application | `curl` to 127.0.0.1:3000 and 5000 | no answer or error |
| NGINX | `nginx -t`, error log | 502, 403 or failed start |

## System checks (after the fix)
```
$ ip -br a | grep -v veth
lo               UNKNOWN        127.0.0.1/8 ::1/128 
enp0s31f6        DOWN           
wlp0s20f3        UP             192.168.29.79/24 IPV6-REDACTED/64 IPV6-REDACTED/64 fe80::ff00:79ce:ef4e:c894/64 
docker0          UP             172.17.0.1/16 fe80::68f6:a9ff:fe26:6371/64 
br-349aac8c92cf  UP             172.18.0.1/16 fe80::b877:ceff:fe6f:d646/64 
br-4748afb04b83  DOWN           172.19.0.1/16 fe80::181b:aff:febd:bfc7/64 
br-2bccb7a57b12  UP             172.20.0.1/16 fe80::8418:adff:fef5:c072/64 

$ ip route
default via 192.168.29.1 dev wlp0s20f3 proto dhcp metric 600 
169.254.0.0/16 dev wlp0s20f3 scope link metric 1000 
172.17.0.0/16 dev docker0 proto kernel scope link src 172.17.0.1 
172.18.0.0/16 dev br-349aac8c92cf proto kernel scope link src 172.18.0.1 
172.19.0.0/16 dev br-4748afb04b83 proto kernel scope link src 172.19.0.1 linkdown 
172.20.0.0/16 dev br-2bccb7a57b12 proto kernel scope link src 172.20.0.1 
192.168.29.0/24 dev wlp0s20f3 proto kernel scope link src 192.168.29.79 metric 600 

$ resolvectl status | head -20
Global
       Protocols: -LLMNR -mDNS -DNSOverTLS DNSSEC=no/unsupported
resolv.conf mode: stub

Link 2 (enp0s31f6)
Current Scopes: none
     Protocols: -DefaultRoute +LLMNR -mDNS -DNSOverTLS DNSSEC=no/unsupported

Link 3 (wlp0s20f3)
    Current Scopes: DNS
         Protocols: +DefaultRoute +LLMNR -mDNS -DNSOverTLS DNSSEC=no/unsupported
Current DNS Server: 192.168.29.1
       DNS Servers: 192.168.29.1 IPV6-REDACTED

Link 4 (docker0)
Current Scopes: none
     Protocols: -DefaultRoute +LLMNR -mDNS -DNSOverTLS DNSSEC=no/unsupported

Link 5 (br-349aac8c92cf)
Current Scopes: none

$ getent hosts app.company.local
127.0.0.1       app.company.local
127.0.0.1       app.company.local

$ curl -s http://127.0.0.1:5000/health
{"status": "healthy"}
$ sudo ss -ltnp | grep -E ':(22|80|443|3000|5000) ' | cut -c1-90
LISTEN 0      5          127.0.0.1:3000       0.0.0.0:*    users:(("python3",pid=395497,fd
LISTEN 0      511          0.0.0.0:443        0.0.0.0:*    users:(("nginx",pid=413648,fd=1
LISTEN 0      511          0.0.0.0:80         0.0.0.0:*    users:(("nginx",pid=413648,fd=8
LISTEN 0      5          127.0.0.1:5000       0.0.0.0:*    users:(("python3",pid=413376,fd
LISTEN 0      511             [::]:443           [::]:*    users:(("nginx",pid=413648,fd=1
LISTEN 0      511             [::]:80            [::]:*    users:(("nginx",pid=413648,fd=9

$ sudo ufw status
Status: inactive

```

## Additional checks
```
PING 192.168.29.1 (192.168.29.1) 56(84) bytes of data.

--- 192.168.29.1 ping statistics ---
3 packets transmitted, 0 received, 100% packet loss, time 2035ms

<h1>Frontend running through NGINX</h1>
-P OUTPUT ACCEPT
```
The domain is resolved by /etc/hosts. The OUTPUT policy shows whether outgoing traffic is blocked.

Note: the screenshots were taken later on a different network, where the laptop IP was 172.16.10.21.

## Gateway recheck
The ping to 192.168.29.1 above was run after the laptop had changed networks, so it does not test the current gateway.
```
default via 172.16.10.1 dev wlp0s20f3 proto dhcp metric 600 
PING 172.16.10.1 (172.16.10.1) 56(84) bytes of data.

--- 172.16.10.1 ping statistics ---
3 packets transmitted, 0 received, 100% packet loss, time 2026ms

172.16.10.1 dev wlp0s20f3 lladdr 18:fd:74:b3:1f:73 REACHABLE
```
