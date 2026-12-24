// ============================================================
// Matrix Harmony - 08: 位相と干渉
// ============================================================
// 最初に MatrixHarmonyLib.scd を評価しておくこと。
//
// aarray には複素数も渡せる。絶対値が音量、偏角が位相になる。
// 位相が効くのは、別々のマスが同じ周波数になったとき(縮退)。
// 干渉を聴くときは、成分が左右に分かれないよう panC を使う。
// ============================================================

m.boot;

~out = m.matrix;
~out.play;


// ===== 同じ音量、違う位相 =====

// 1. 全部の位相が0。重なった周波数は強め合う
m.send(~out, \base, 200,
	\farray, m.harm(8) *.x m.intv(8, m.perfect5),
	\aarray, m.ampFlat(64),
	\parray, m.panC(64));

// 2. 音程列を1音おきに反転。重なっていた14の周波数だけが消える
m.send(~out, \base, 200,
	\farray, m.harm(8) *.x m.intv(8, m.perfect5),
	\aarray, m.ampFlat(64) * (1!8 *.x m.phase((0..7) * pi)),
	\parray, m.panC(64));

// 3. 振幅が1/kなら打ち消しは不完全で、弱く残る
m.send(~out, \base, 200,
	\farray, m.harm(8) *.x m.intv(8, m.perfect5),
	\aarray, m.ampInv(8, 8) * (1!8 *.x m.phase((0..7) * pi)),
	\parray, m.panC(64));

// 4. 縮退のない短2度では、同じ反転をしても消える周波数はない
m.send(~out, \base, 200,
	\farray, m.harm(8) *.x m.intv(8, m.minor2),
	\aarray, m.ampFlat(64) * (1!8 *.x m.phase((0..7) * pi)),
	\parray, m.panC(64));


// ===== どこが干渉しているかを調べる =====

// 重なっている周波数と、干渉後の振幅を表示する
(
var base = 200;
var freqs = m.harm(8) *.x m.intv(8, m.perfect5);
var amps = m.ampInv(8, 8) * (1!8 *.x m.phase((0..7) * pi));
m.degen(freqs).do { |group|
	"% Hz  %  |a| = %".format(
		(freqs[group[0]] * base).round(0.1),
		group.collect { |n| "k%j%".format((n div: 8) + 1, n % 8) },
		amps[group].sum.magnitude.round(0.0001)
	).postln
};
)


// ===== 干渉の角度を回す =====

// 隣りあう音の位相差を0から2piまで一周させる。
// 重なった周波数だけが消えて戻り、ほかの周波数は鳴りつづける。
(
var steps = 16;
x = TaskProxy.new;
x.source = {
	loop {
		steps.do { |i|
			m.send(~out, \base, 200,
				\farray, m.harm(8) *.x m.intv(8, m.perfect5),
				\aarray, m.ampFlat(64) * (1!8 *.x m.phase((0..7) * (i / steps * 2pi))),
				\parray, m.panC(64));
			1.wait;
		}
	}
};
x.play;
)
x.stop;


// ===== 波形の形と位相 =====

// 低い基音では、縮退がなくても位相の違いが音色として聴きとれることがある

// 64倍音、位相0: 1周期に1回とがるパルス
m.send(~out, \base, 40,
	\farray, m.harm(64), \aarray, m.ampFlat(64), \parray, m.panC(64));

// 同じ64倍音、同じ音量で、位相だけランダム
m.send(~out, \base, 40,
	\farray, m.harm(64), \aarray, m.ampFlat(64) * m.phaseR(64), \parray, m.panC(64));


// ===== 位相の補間 =====

p.fadeTime = 0;
~out = m.interp;

// a から -a へ。振幅は0を通るので、中間で無音になる
(
var freqs = m.harm(8) *.x m.intv(8, m.perfect5);
var amps = m.ampInv(8, 8);
m.send(~out, \dur, 10, \base1, 200, \base2, 200,
	\farray1, freqs, \farray2, freqs,
	\aarray1, amps, \aarray2, amps * -1,
	\parray1, m.panC(64), \parray2, m.panC(64));
)

// a から ia へ。複素平面の原点を通らないので、音は途切れない
(
var freqs = m.harm(8) *.x m.intv(8, m.perfect5);
var amps = m.ampInv(8, 8);
m.send(~out, \dur, 10, \base1, 200, \base2, 200,
	\farray1, freqs, \farray2, freqs,
	\aarray1, amps, \aarray2, amps * Complex(0, 1),
	\parray1, m.panC(64), \parray2, m.panC(64));
)

// 1音おきに反転させていく。重なった周波数だけが10秒かけて沈む
(
var freqs = m.harm(8) *.x m.intv(8, m.perfect5);
var rotate = 1!8 *.x m.phase((0..7) * pi);
m.send(~out, \dur, 10, \base1, 200, \base2, 200,
	\farray1, freqs, \farray2, freqs,
	\aarray1, m.ampFlat(64), \aarray2, m.ampFlat(64) * rotate,
	\parray1, m.panC(64), \parray2, m.panC(64));
)

// --- 終了 ---
~out.stop;
m.finish;
