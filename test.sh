#!/bin/bash
# Runs awdl-auto against a fake ifconfig, a fake TwinDesk and fake logs. Nothing on this Mac changes.
cd "$(dirname "$0")"; T=$(mktemp -d); L=$T/log; EV=$T/events; K=$T/keep; N=$T/bytes; S=$T/sockets
AD="x sharingd[1:2] [com.apple.sharing:AirDropNW] AirDrop browse"
cat > $T/ifconfig <<X
#!/bin/bash
case "\$2" in up|down) echo \$2 > $T/if;; *) [ "\$(cat $T/if)" = up ] && echo "awdl0: flags=1<UP,RUNNING>" || echo "awdl0: flags=1<RUNNING>";; esac
X
chmod +x $T/ifconfig; echo up > $T/if; echo 0 > $N; : > $EV; : > $S; echo "x [kvm] driven -> home" > $L
cp /bin/sleep $T/FakeTwin; codesign -f -s - $T/FakeTwin 2>/dev/null
twin() { $T/FakeTwin 600 & FP=$!; disown; }
run() { IFCONFIG=$T/ifconfig APP=FakeTwin TICK=1 STATE=$T/state KEEP_FOR=6 TRAFFIC=$N SOCKETS=$S EVENTS=$EV /bin/bash ./awdl-auto $L $K 4 >> $T/out 2>&1 & D=$!; disown; sleep 2; }
ok=0; bad=0
is() { local g="$(cat $T/if) / $(cat $T/state 2>/dev/null)"; if [ "$g" = "$2" ]; then ok=$((ok+1)); echo "ok    $1"; else bad=$((bad+1)); echo "FAIL  $1: got '$g', want '$2'"; fi; }
twin; run; is "starts at home" "up / on home"
echo "x [kvm] home -> driven" >> $L; sleep 2.5; is "driven: off" "down / off driven"
echo "$AD start handler called" >> $EV; sleep 1.5; is "AirDrop opened while driven: on" "up / on airdrop"
sleep 5; is "stays on while AirDrop is open" "up / on airdrop"
echo "$AD stop handler called" >> $EV; sleep 2; is "just closed: still on" "up / on airdrop"
sleep 5; is "a while after: off again" "down / off driven"
touch $K; sleep 2.5; is "asked for: on" "up / on asked"
rm $K; sleep 3.5; is "back to automatic: off" "down / off driven"
touch $K; sleep 9.5; is "asked for, then it runs out: off" "down / off driven"
rm -f $K; ln -s /etc/hosts $K; sleep 2; is "a link isn't followed" "down / off driven"; rm $K
echo up > $T/if; sleep 3; is "macOS turned it on: off again" "down / off driven"
echo "x [kvm] driven -> home (gone)" >> $L; sleep 2; is "just home: still off" "down / off driven"
sleep 5; is "home for a while: on" "up / on home"
echo "$AD start handler called" >> $EV; sleep 1.5; is "AirDrop at home" "up / on home"
echo "x [kvm] home -> driven" >> $L; sleep 2.5; is "driven with AirDrop open: stays on" "up / on airdrop"
echo "$AD stop handler called" >> $EV; sleep 7.5; is "closed: off" "down / off driven"
echo "x [kvm] driven -> home" >> $L; sleep 7; is "home: on" "up / on home"
(for i in $(seq 60); do echo $((i*100000)) > $N; sleep 0.2; done) & W=$!; echo "x [kvm] home -> driven" >> $L; sleep 5; is "a transfer is running: stays on" "up / on transfer"
kill $W; sleep 4; is "transfer done: off" "down / off driven"
echo up > $T/if; (for i in $(seq 40); do echo $((9000000+i*100000)) > $N; sleep 0.2; done) & W=$!; sleep 4; is "macOS turned it on for a transfer: stays on" "up / on transfer"
kill $W; sleep 4; is "that one done: off" "down / off driven"
echo "x [kvm] driven -> home" >> $L; sleep 7
IPAD="tcp6 0 0 fe80::1%awdl0.7000 fe80::2%awdl0.5000"
echo "$IPAD ESTABLISHED" > $S; echo "x [kvm] home -> driving" >> $L; sleep 4; is "driving with an iPad on AWDL: stays on" "up / on transfer"
echo "$IPAD TIME_WAIT" > $S; sleep 4; is "driving, the iPad is gone: off" "down / off driving"
echo "$AD start handler called" >> $EV; sleep 1.5; is "driving, AirDrop opened: on" "up / on airdrop"
echo "$AD stop handler called" >> $EV; sleep 7.5; is "driving, closed: off" "down / off driving"
echo "x [kvm] driving -> home" >> $L; sleep 7; is "done driving: on" "up / on home"
echo "x [kvm] home -> driving" >> $L; sleep 3
mv $L $L.1; echo "x [kvm] driven -> home" > $L; sleep 8; is "a new log file: on" "up / on home"
echo "x [kvm] home -> driven" >> $L; sleep 3; kill $FP; sleep 3; is "TwinDesk quit: on" "up / on home"
twin; echo "x [kvm] home -> driven" >> $L; sleep 3; is "driven again" "down / off driven"
kill $D; sleep 2; is "stopped: on" "up / "; pgrep -f "tail -n 0 -F $T" >/dev/null && { bad=$((bad+1)); echo "FAIL  tails left"; }
echo down > $T/if; echo "x [kvm] driven -> home" >> $L; run; is "it was left off: on" "up / on home"
echo "x [kvm] home -> driven" >> $L; sleep 2.5; pkill -f "tail -n 0 -F $EV"; sleep 8; is "lost a log: on, and it ends" "up / "
kill -0 $D 2>/dev/null && { bad=$((bad+1)); echo "FAIL  still running"; kill $D; }
kill $FP; echo "$ok passed, $bad failed"; [ $bad = 0 ] || cat $T/out; rm -rf $T; [ $bad = 0 ]
