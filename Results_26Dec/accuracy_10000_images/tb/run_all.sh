V=/work/accuracy_10k/vec; L=/out/logs; t0=$(date +%s); rm -f $L/full_*.log
S="0 3334 6667"; for s in $S; do n=3333; [ $s = 0 ] && n=3334
  /b/rc_core/vsim +VEC=$V +START=$s +COUNT=$n > $L/full_core_$s.log 2>&1 &
  /b/rc_axis/vsim +VEC=$V +START=$s +COUNT=$n > $L/full_axis_$s.log 2>&1 &
  /b/fk/obj/vsim $V $s $n > $L/full_finn_$s.log 2>&1 &
done; wait; echo "finished in $(( $(date +%s)-t0 )) s"; for k in core axis finn; do echo "== $k"; grep -hE "MISMATCH|ERROR|RESULT|STAGE4" $L/full_${k}_*.log; done
