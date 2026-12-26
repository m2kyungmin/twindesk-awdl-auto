# AWDL Auto for TwinDesk

Drive one Mac from another with [TwinDesk](https://github.com/InukaAsith/TwinDesk) over Wi-Fi without
the pointer stuttering, and keep AirDrop.

*한국어 설명은 [아래](#한국어)에 있습니다.*

macOS uses AWDL, a direct Wi-Fi link, for AirDrop and other nearby-device features. On my Macs it made
the round trip between them jump about once a second, and the pointer and scrolling with it
([InukaAsith/TwinDesk#721](https://github.com/InukaAsith/TwinDesk/issues/721)). This turns AWDL off
only while the Mac is being driven.

| | average | over 50 ms |
|---|---|---|
| AWDL on | 16 ms | 9.7% |
| being driven, AWDL off | 6 ms | 0% |

One pair of Macs, one router, a 17-second drive, with the first version. Yours may differ.

## What it does

- The other computer's pointer arrives: AWDL goes off. It's back a minute after the pointer leaves.
- You open AirDrop on the driven Mac, or a share menu that looks for AirDrop devices: AWDL comes back
  at once and a note on screen says so. It goes off again a minute after you close it.
- Something is already moving over AWDL when the pointer arrives, such as a file: it waits.
- The menu bar icon shows the state and can keep AWDL on for five minutes. Use that before someone
  sends **to** this Mac: while AWDL is off, their device can't see it, and this Mac can't tell.

It's not part of TwinDesk and not made by its author.

## Install

On the Mac that is being driven, with the Command Line Tools (`xcode-select --install`):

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
  logs and AWDL's traffic counters, writes a small state file, and sends nothing anywhere.
- It needs TwinDesk's **Multi-device** mode, whose log says when the pointer crosses.
- It relies on lines in TwinDesk's and macOS's logs. An update to either can stop it from noticing.
- Opening AirDrop on the driven Mac also wakes AWDL on other Macs nearby, the one you drive from included, and
  this doesn't touch that one. On mine it was still on 17 minutes after AirDrop was closed, and the round trip
  stayed at 20 to 35 ms instead of 10 to 13.
- An AirDrop window left open for more than 30 minutes no longer keeps AWDL on.
- The menu bar button only works for the user who installed it.
- Made and tried on macOS 27.3. `./test.sh` checks the logic with a fake `ifconfig`.
- Its own log is `/var/log/awdl-auto.log`.

## 한국어

TwinDesk로 다른 컴퓨터에서 이 Mac을 조작하는 동안에만 AWDL을 꺼서, Wi-Fi에서 커서와 스크롤이 1초마다
끊기는 문제를 줄입니다.

- 커서가 넘어오면 AWDL을 끄고, 돌아간 뒤 1분이 지나면 다시 켭니다.
- 조작 중에 AirDrop을 열면 바로 켜고 화면에 안내를 띄웁니다. 닫고 1분이 지나면 다시 끕니다.
- 커서가 넘어올 때 이미 파일을 주고받는 중이면, 끝날 때까지 끄지 않습니다.
- 다른 기기에서 이 Mac**으로** 보낼 때는 이 Mac이 알아챌 수 없습니다. 메뉴 막대 아이콘에서
  «5분 동안 AWDL 켜 두기»를 먼저 누르세요.

조작받는 Mac에서 AirDrop을 열면 조작하는 Mac의 AWDL도 함께 켜지는데, 이 프로그램은 그쪽을 끄지 않습니다.
제 Mac에서는 AirDrop을 닫고 17분이 지나도 켜져 있었고, 그동안 지연이 10~13ms에서 20~35ms로 늘었습니다.

설치와 제거는 위 명령과 같습니다. AWDL을 끄려면 관리자 권한이 필요해 도우미가 root로 실행됩니다.
TwinDesk의 Multi-device 모드에서만 작동하며, TwinDesk나 macOS의 기록 형식이 바뀌면 멈출 수 있습니다.

## License

MIT
