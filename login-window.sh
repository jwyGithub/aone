#!/bin/bash

set -u

parse_hms() {
    local h m s
    [[ $1 =~ ^([0-9]{1,2})(:([0-9]{1,2})(:([0-9]{1,2}))?)?$ ]] || return 1
    h=$((10#${BASH_REMATCH[1]}))
    m=$((10#${BASH_REMATCH[3]:-0}))
    s=$((10#${BASH_REMATCH[5]:-0}))
    (( h < 24 && m < 60 && s < 60 )) || return 1
    printf '%s\n' "$((h * 3600 + m * 60 + s))"
}

week=${AUTO_LOGIN_WEEK:-[1,2,3,4,5,6,0]}
week=${week//[[:space:]]/}
if [[ ! $week =~ ^\[([0-6](,[0-6])*)?\]$ ]]; then
    printf '自动登录星期配置非法（%s），请使用 [1,2,3,4,5] 这样的格式\n' "$week" >&2
    exit 1
fi

range=${AUTO_LOGIN_TIME_RANGE:-}
range=${range//[[:space:]]/}
if [[ -n $range ]] && { [[ $range != *-* ]] || ! start=$(parse_hms "${range%%-*}") || ! end=$(parse_hms "${range#*-}"); }; then
    printf '自动登录时间段配置非法（%s），请使用 08:00-22:00 这样的格式\n' "$AUTO_LOGIN_TIME_RANGE" >&2
    exit 1
fi

if ! local_datetime=$(date '+%w %H:%M:%S') ||
    ! read -r weekday local_time <<< "$local_datetime" ||
    [[ ! $weekday =~ ^[0-6]$ ]] ||
    ! now=$(parse_hms "$local_time"); then
    printf '无法读取当前本地时间\n' >&2
    exit 1
fi

days=${week#\[}
days=${days%\]}
if [[ ,$days, != *",$weekday,"* ]]; then
    printf '当前本地星期编号 %s 不在自动登录星期（%s）内\n' "$weekday" "$week" >&2
    exit 1
fi

[[ -z $range ]] && exit 0

if (( start <= end )); then
    (( now >= start && now <= end )) && exit 0
else
    # 跨午夜区间，如 22:00-06:00。
    (( now >= start || now <= end )) && exit 0
fi

printf '当前本地时间 %s 不在自动登录时间段（%s）内\n' "$local_time" "$range" >&2
exit 1
