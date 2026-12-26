# AWDL Auto for TwinDesk

Drive one Mac from another with [TwinDesk](https://github.com/InukaAsith/TwinDesk) over Wi-Fi without
the pointer stuttering, and keep AirDrop.

*한국어 설명은 [아래](#한국어)에 있습니다.*

macOS uses AWDL, a direct Wi-Fi link, for AirDrop and other nearby-device features. On my Macs it made
the round trip between them jump about once a second, and the pointer and scrolling with it
([InukaAsith/TwinDesk#721](https://github.com/InukaAsith/TwinDesk/issues/721)). This turns AWDL off
only while TwinDesk is driving, on whichever of the two Macs it's installed. Install it on both: either Mac's
AWDL is enough to slow the pointer.

| round trip between the two Macs | average | over 50 ms |
|---|---|---|
| AWDL on, and busy on the Mac I drive from | 33 ms | 21% |
| AWDL off on both | 11 ms | 2% |

One pair of Macs, one router: two minutes before a drive, then the 80 seconds AWDL was off. Yours may differ.

## What it does

- The pointer crosses to the other Mac: AWDL goes off on both. It's back a minute after the pointer returns.
- You open AirDrop on one of them, or a share menu that looks for AirDrop devices: AWDL comes back
  there at once and a note on screen says so. It goes off again a minute after you close it.
- Something is already moving over AWDL when the pointer arrives, such as a file: it waits.
- On the Mac you drive from, it also waits while a device is connected over AWDL, which is meant for an iPad
  used as a display (Sidecar). Not tried with one yet.
- The menu bar icon shows the state and can keep AWDL on for five minutes. Use that before someone
  sends **to** this Mac: while AWDL is off, their device can't see it, and this Mac can't tell.

It's not part of TwinDesk and not made by its author.

## Install

On each of the two Macs, with the Command Line Tools (`xcode-select --install`):

```bash
git clone https://github.com/m2kyungmin/twindesk-awdl-auto.git
cd twindesk-awdl-auto
./build.sh
sudo ./install.sh
```

To remove it: `sudo ./uninstall.sh`

## Good to know

- A helper runs **as root**, because turning AWDL off needs it. It's one shell script, `awdl-auto`:
  read it first. It runs `ifconfig awdl0 up` or `down`, reads two
  logs, AWDL's traffic counters and the list of open connections, writes a small state file, and sends nothing
  anywhere.
- It needs TwinDesk's **Multi-device** mode, whose log says when the pointer crosses.
- It relies on lines in TwinDesk's and macOS's logs. An update to either can stop it from noticing.
- While you drive, AirDrop between the two Macs needs AWDL on both: open AirDrop on one and choose "Keep AWDL
  on for 5 minutes" on the other.
- Opening AirDrop also wakes AWDL on other Macs nearby. If this isn't installed on the Mac you drive from, that
  can last: mine was still on 17 minutes later, with a round trip of 20 to 35 ms instead of 10 to 13.
- Now and then the pointer jumps back once as it crosses ("stopped answering" in TwinDesk's log); cross again and
  it stays. That is a bug in TwinDesk (seen in 3.4.1), with or without this program.
- An AirDrop window left open for more than 30 minutes no longer keeps AWDL on.
- The menu bar button only works for the user who installed it.
- Made and tried on macOS 27.3. `./test.sh` checks the logic with a fake `ifconfig`.
- Its own log is `/var/log/awdl-auto.log`.

## 한국어

TwinDesk로 다른 Mac을 조작하는 동안에만 AWDL을 꺼서, Wi-Fi에서 커서와 스크롤이 1초마다
끊기는 문제를 줄입니다. 어느 한쪽의 AWDL만 통신 중이어도 느려지므로 **두 Mac에 모두** 설치하세요.

- 커서가 다른 Mac으로 넘어가면 두 Mac의 AWDL을 끄고, 돌아온 뒤 1분이 지나면 다시 켭니다.
- 조작 중에 AirDrop을 열면 그 Mac의 AWDL을 바로 켜고 화면에 안내를 띄웁니다. 닫고 1분이 지나면 다시 끕니다.
- 커서가 넘어올 때 이미 파일을 주고받는 중이면, 끝날 때까지 끄지 않습니다.
- 커서가 넘어가자마자 가끔 한 번 되돌아올 수 있습니다. 이 프로그램과 상관없는 TwinDesk의 버그이며(3.4.1에서 확인), 다시 넘기면 됩니다.
- 조작하는 Mac에서는 AWDL로 연결된 기기가 있어도 끄지 않습니다. iPad를 보조 화면(Sidecar)으로 쓸 때를 위한
  것이며, 아직 iPad로 시험하지는 않았습니다.
- 조작 중에 두 Mac끼리 AirDrop을 쓰려면 한쪽에서 AirDrop을 열고, 다른 쪽에서는 «5분 동안 AWDL 켜 두기»를 누르세요.
- 다른 기기에서 이 Mac**으로** 보낼 때는 이 Mac이 알아챌 수 없습니다. 메뉴 막대 아이콘에서
  «5분 동안 AWDL 켜 두기»를 먼저 누르세요.

설치와 제거는 위 명령과 같습니다. AWDL을 끄려면 관리자 권한이 필요해 도우미가 root로 실행됩니다.
TwinDesk의 Multi-device 모드에서만 작동하며, TwinDesk나 macOS의 기록 형식이 바뀌면 멈출 수 있습니다.

## License

MIT
