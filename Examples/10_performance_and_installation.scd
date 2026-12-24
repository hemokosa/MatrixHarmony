// ============================================================
// Matrix Harmony - 10: ライブとインスタレーション
// ============================================================
// 最初に MatrixHarmonyLib.scd を評価しておくこと。
//
// 前半は手で書き換えながら演奏する素材、後半は放置して鳴らす素材。
// ============================================================

m.boot;


// ===== ライブ・コーディング: 二つの層を重ねる =====

p.fadeTime = 4;
~low = m.matrix;
~high = m.matrix;
~low.play;
~high.play;

// 低い層: 積の和音で土台をつくる
m.send(~low, \base, 55, \level, 0.4,
	\farray, m.harm(8) *.x m.intv(8, m.perfect5),
	\aarray, m.ampInv(8, 8),
	\parray, m.panC(64));

// 高い層: もつれた和音を重ねる。何度も評価して選ぶ
m.send(~high, \base, 220, \level, 0.3,
	\farray, m.harm(8) *.x m.intv(8, m.major2),
	\aarray, m.ampDiag(8).clump(8).scramble.flat,
	\parray, m.panR(64));

// 低い層の縮退を打ち消し、残った周波数だけで支える
m.send(~low, \aarray, m.ampFlat(64) * (1!8 *.x m.phase((0..7) * pi)));

// 高い層を1音ずつの断片にする
m.send(~high, \aarray, m.normalize(m.proj(m.ampRand(64), 8, nil, 8.rand)) * 0.3);

// 高い層を消す
~high.stop(8);
~low.stop(8);


// ===== インスタレーション: 終わらない和声進行 =====

// 前の和音の終点から次の和音へ補間しつづける。
// もつれは sin 波でゆっくり増減し、約20分で一巡する。
p.fadeTime = 0;
~out = m.interp;
~out.play;

(
var dur = 20, period = 1200, step = 0;
var pool = [m.perfect5, m.perfect4, m.major3, m.minor3];
var chord = { |mix|
	(farray: m.harm(8) *.x m.intv(8, pool.choose),
		aarray: m.normalize(
			m.ampInv(8, 8).blend(m.ampDiag(8).clump(8).scramble.flat, mix)
			* (1!8 *.x m.phaseR(8))),
		parray: m.panR(64))
};
var current = chord.(0);
x = TaskProxy.new;
x.source = {
	loop {
		var mix = 0.5 - (0.5 * cos(step * dur / period * 2pi));
		var target = chord.(mix);
		m.send(~out, \level, 0.3, \dur, dur,
			\base1, 55, \base2, 55,
			\farray1, current.farray, \farray2, target.farray,
			\aarray1, current.aarray, \aarray2, target.aarray,
			\parray1, current.parray, \parray2, target.parray);
		"mix %  entanglement %".format(
			mix.round(0.01), m.entanglement(target.aarray).round(0.01)).postln;
		current = target;
		step = step + 1;
		dur.wait;
	}
};
x.play;
)
x.stop;

// --- 終了 ---
~out.stop;
m.finish;
