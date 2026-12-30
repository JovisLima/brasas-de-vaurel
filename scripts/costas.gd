## Onde ficam as peças que o personagem leva nas costas (armas guardadas, escudo, harpa): um nó no esqueleto que segue a
## linha das costas, do quadril ao peito. Presas só ao osso do peito, elas abriam em baixo quando ele o curva para a
## frente: parado, o pé do cabo ficava a mais de 20 cm da cintura.
## Dentro dele, 1 unidade = 1 metro, a origem é o osso do peito (Spine2), +X é a esquerda dele, +Y sobe pelas costas e +Z
## é a frente: os mesmos eixos de Equipamento.anexo(modelo, "UpperChest"), com o corpo reto.
extends Node3D

const Tripo = preload("res://scripts/tripo.gd")

const NOME := "Costas"

## Relevo das costas, medido em cada corpo com cada armadura (tests/medir_costas.gd): em cada casa de CASA m, a partir
## de DE, quantos cm para trás a roupa ou a armadura chega. Cada letra é um número (CIFRA, menos 20); "." = nada ali.
const DE := Vector2(-0.4, -0.7)
const CASA := 0.05
const COLUNAS := 16
const LINHAS := 24
const CIFRA := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
const NADA := -1.0
## Fora do relevo, até a altura dos ombros, estão os braços, que balançam: a arma não desce além daqui (m).
const BRACOS := 0.07
const OMBROS := 0.1
## O redondo dos ombros, dos dois lados do pescoço: [meia largura, altura, até onde vai para trás] (m).
const OMBRO := [0.26, 0.27, 0.11]
## Daqui para cima é a cabeça, que balança mais que as costas na corrida: a folga que ela pede (m).
const CABECA := [0.35, 0.04]
const RELEVO := {
	"m nenhuma": "......................................................................XYYZX........MUYZZZZYUO.......TXYYZZXTK.......RWYYYYWS........OSUUVVUP........NRSTTTSN........PTTTTTTP........TWVVVVVS........WYYWWYXU.........YZXXYY...........YYYY.............YYX.............TT.............TUQ.............TSQP............NNNM............MPPN............ORQO...........LORRP............NQQO......",
	"m gibao_casca": "...................................................................PVYZZZZYVQ......SZcdeedcZS......VacdeeddZU......UZXZZZZXUO.......TVXYYYWS........TVWXXXWS........VYYYXXXU.......RWaaaZZZX.......UYcbbbbaXS......VZdccbbbYS.........dbbcb............dab.............YY.............TYX.............UVVT............RTRQ...........OSUTRN..........PRTSSN...........PRRP............MPOM......",
	"m gibao_la": "...................................................................PVYZZZZYVQ......QXabbbbaXR......SXacccbaXR......QWaZaaaYWR......LTXYZZZXU........SVXXXXWT........UXXXXXWU.......PXZZZYYYW.......TabbaaaaYT......WbccbbbaZU........bcbbba...........bbba............XZZZ............WZVT...........OVVUTO..........MQRQPM..........LQRRQN..........KQRRQN...........PRRPK...........NQPO......",
	"m couraca_pedra": "...................................................................PVYZZZZYVQ......QVYbbbaZWR......RXabbbbaYS......OWYWWWWVTR.......UWYYZZYV........TWXYYYXT.......MUXYXXYXU.......QXaZZZZZW.......UabbaZaaYU......MaccbbbaZT........bdcbZb...........bbbY............WXW.............WZY............SVWVT...........ORSSQ...........PTUTSN..........OSUTRM...........PRQN............NPOL......",
	"m capa_charco": "...................................................................PVYZZZZYVQ.....NRVYZcdcbYU.....MVYbcccbaZV......QUXZaaaYV........TWXYYYXU........SVWXXXWS........UWXXWXWT........XYZYYYYV........YaaaaaZW.........acbabY...........cbbZ............abZX............WXW.............WXV............RVWUTQ..........OSTTRM..........MSUTSL..........LRTTRK...........PTSP............LRQM......",
	"m manto_sal": "...................................................................PVYZZZZYVQ......PVYZZaZYWR......OVXZZaaYWR......NUXYZZZYVO.......SVXYYYXU........RVWXXXWT........TWXWXXXU........XZaZZZZW........ZbbbbbaY.........cdcccbZ..........dccca...........ddcb............XaY.............UYZ............SVXVT............RTSQL...........STTRN...........SSSQL...........RSRO............MRQM......",
	"m couraca_ferro": "...................................................................PVYZZZZYVQ......QVabbcbaXT......RWabcccaXS......PVZYZZZXUS.......SVWYYXWS........RUWXXWVR........SVWXXWWT.......MVWXZZYXU.......UWYZaaaYVQ......WYYabbaYVL.........bbaY............bbZX............WXW.............WXY............TVWWUQ..........NRRQQM..........NSTTRM..........OSTTSO..........KQSSQ............NQPN......",
	"m armadura_eco": "...................................................................PVYZZZZYVQ......RXbdeedcZT......SYbefeecaT......RXWXXXYVTR......LUXYaaaZWL.......SVWXXYWT........UXXWWXWU.......QWYXYYZYW.......VZZZZaaaXU......YabccbbbZK.........bcccb............bbY.............Xa.............VXZ............SVVVVR..........NQRQQN..........MRTSRN..........OSTSRN...........ORRP............MPOL......",
	"m carapaca": "...................................................................PVYZZZZYVQ......QUYbbbbZXR......RXZbcccbXT......RWZbbbaaXU......OTYZaaZYWP......MSVWXXWVTL......NUXXWXXXU.......QXaaZZZZW.......UZbcbaaaXU......XacccbbbZ..........ccbcb............bbb.............Ya.............TYY............PUUUS...........OSTTR...........QUVVTM..........PTVVTN...........RTTQ............PSRO......",
	"m couraca_brasa": "...................................................................PVYZZZZYVQ......QVYbbbaZWR......RXabbbbaYS......OWYWWWWVTR.......UWYYZZYV........TWXYYYXT.......MUXYXXYXU.......QXaZZZZZW.......UabbaZaaYU......MaccbbbaZT........bdcbZb...........bbbY............WXW.............WZY............SVWVT...........ORSSQ...........PTUTSN..........OSUTRM...........PRQN............NPOL......",
	"m traje_geada": "...................................................................PVYZZZZYVQ......QXabbbbaXR......SXacccbaXR......QWaZZZZXWR.......TVXYYYWT........TVWXXXWS........VYYYXXXU.......RWaaaZZZX.......UYcbbbbaXS......VZdccbbbYS.........dbbcb............dab.............YY.............TYX............OUVVTN..........MQRQPM..........LQRRQN..........KQRRQN...........PRRPK...........NQPO......",
	"m traje_brasa": "...................................................................PVYZZZZYVQ......PVYZZaZYWR......OVXZZaaYWR......NUXYZZZYVO.......SVXYYYXU........RVWXXXWT........TWXWXXXU........XZaZZZZW........ZbbbbbaY.........cdcccbZ..........dccca...........ddcb............XaY.............UYZ............SVXVT............RTSQL...........STTRN...........SSSQL...........RSRO............MRQM......",
	"m vigilia": "...................................................................PVZaaaaYVQ......QVZbbbaZWR......RXabbbbaYS......OWYYZZZXTR.......SVWYYXWS........RUWXXWVR........SVWXXWWT.......MVWXZZYXU.......UWYZaaaYVQ......WYYabbaYVL.........bbaY............bbZX............WXW.............WXY............TVWWUQ..........NRRQQM..........NSXTRM..........OSYTSO..........KQXSQ............NXPN......",
	"m rastreador": "...................................................................PVYZZZZYVQ.....NRVYZcdcbYU.....MVYbcccbaZV......QWYZaaaYVO......LTXYZZZXU........SVXXXXWT........UXXXXXWU.......PXZZZYYYW.......TabbaaaaYT......WbccbbbaZU........bcbbba...........bbba............XZZZ............WZVT...........OVVUTO...........RTSQM...........STTRN...........SSSQL...........RSRO............MRQM......",
	"m quebra_colossos": "...................................................................PVZaaaaYVQ......QUZbbbbZXR......RXZbcccbXT......RWZbbbaaXU......LUXYaaaZWL.......SVWXXYWT........UXXWWXWU.......QWYXYYZYW.......VZZZZaaaXU......YabccbbbZK.........bcccb............bbY.............Xa.............VXZ............SVVVVR..........PSTTSN..........QUVVTM..........PTVVTN...........RTTQ............PSRO......",
	"m silencio": "...................................................................PVZaaaaYVQ......RXbdeedcZT......SYbefeecaT......RXWYZZYXTR.......SVXYYYXU........RVWXXXWT........TWXWXXXU.......NXZaZZZZW........ZbbbbbaY.........cdcccbZ..........dccca...........ddcb............XaY.............UYZ............SVXVTS.........QQRSSSSS........QQTUTSSS........QPSUTRSS........QOPRQPSS........QQNPOOSS....",
	"m assassino": "....................................................................MWWWWYVT.......SXZbbbbaYT......SXZbbcbZXT......PWZbddcaWQ......LUZbddcaXO......NVadedcaXL......LXdeecccX.......QZdedcdcY.......SbdcccdbYT.......bbddddbZ..........bccdaV..........ZbcYW.........RXZZYWV.........RYaaZYWM........TXZZYXV.........XabbaYT..........MQSRQ............NRQN............NPPM.............NN.......",
	"m cacador_noturno": ".....................................................................XZa..WSN......SXZbbbbaYS......SXabbccaXS......PWZbddcaXQ......MUZdddcaXM......NVadeggbX.......LXcddifeY.......Sbddeihda.......VbceiigcbU......WacfiidbZV........dhjgdaV.........hihdZW.........ThhfZWV.........hhfdZYWM........hhbYXXV........fhfXXXXT........ghcTSQP..........dWQRQN............NPPM.............NN.......",
	"m algoz": "......................................................................ZaYXW........SXZbbbbaYT......SXabccbZXT......PWZbddcaWN......LUZbddcaX.......NVaccccaX.......LXbcccccX.......QZbcdcdcY.......SZbcccdbYT.......YbddddbZ..........bccdaV..........ZbcYW.........RXZZYWV.........RYaaZYWM........TYZZYXVN........XbcbZXTM.......SbeeedbTQ.........MQRRQ............NPPM.............NN.......",
	"m tecno": "...................................................................................MWXZaaZYVO......NVXaaaaYVO......NVZcddcaXO......LUZcddcaXN......NVaccccaX.......LXbcccccX.......QZbcdcdcY.......SZbcccdbYT.......YbcbccbZ..........bdccaV..........ZbbYV.........RXZZYWV.........RYaaZYWM........TYZZYXVN........WabaZXTM........acddcaSO.........LPRQQ............NPPM.............NN.......",
	"m ceifador": "...................................................................LVXaaaZXVO......QVXaabaYVPL.....PVXaaaaYUP......NUYabbbZWP......LUXabbbZVM.......UYbbbbZV........WZbbbbaW........XaccbcbX........YaddbcaX........PacdceaX.........XadfeZ.........UWYcccW.........WbccaYUN........WbddbYUN........UZbbaYT..........WaaZX............SSQP............QRQN............NPPM.............NN.......",
	"m cavaleiro": "...................................................................MRUZaXXXVQ.....MSXZbbbbaYTO.....SXabbcbaXT......PWZbddcaWN......LUZbddcaX.......NVaccccaX.......LXbcccccX.......QZbcdcdcY.......SZbcccdbYT.......YbcddcbZ..........bdecaV..........ZbbYV.........RXZZYYV.........RYaabYWM........OZdggaW..........MXXXXT...........RSRQ............PRQN............NPPM.............NN.......",
	"m espreitador": ".....................................................................XY....W.......SXZbbbbaYS......SXabbcbZXS......PWZbddcaWM......LUZbddcaX.......NVaccccaX.......LXbcccccX.......QZbcdcdcY.......SZbcccdbYT.......YbcbccbZ..........bdccaV..........ZbbYV.........RXZZYWV.........RYaaZYWM........UYZZXXVN........YabbaYTN.........cccbZN...........RRQP............NPPM.............NN.......",
	"m alquimista": "...................................................................................OVXZaaZYVO......OVXaabbZWO......NUZbddcaXO......LUZdddcaXM......NVadedcaX.......LXcdecccX.......UddddcdcY.......bedeeeecYT......dedeffebZ........eihfefgb........ajhcbdhf........TjhaZdhh........aigaZcge........XfaYXYdZ.........VYXXXW..........NRSRQ............ORQN............NPPM.............NN.......",
	"m feiticeiro": ".....................................................................XV..X.........LUXZZaaZWO......NUXbccbaXR......NVZbcccaWP......NVYbcccaWM.......VZbcccaV........XaccccbX........YaccbcbX........ZaddbcbX........PaddccaX..........dccdZ...........abbbW.........RXZZZWV.........UYaaZYWM........abcbaXVP.........ddedaT...........SSRR............ORQN............MPPM.............NN.......",
	"m mitico": "..OYaaYbeedaVN....OYaaZdffdaWN.....ZbbZdffdaW......YbbadggeaX......ZccbdggebY.....KYcdbdhhfZZM.....ZdddehhfaZR.....bfhijjjigcV.....bfhijiihgc......aeddehgfca......aeeddggecZ......adecdefdcZ......ZddccddcbY......ZcdccccbaY......YccbbbcbaW.......abaaaZaZU.......XZZZZYXW........TYaaZYWM.........WYYXXV..........MXXXXT...........RSRQ............PRQN............NPPM.............NN.......",
	"m roupa_baluarte": "....................................................................UbccdcbaK......MbbcdedcbPN.....SbcdeeffcRM.....WdfgfghgeV......Xdfffffge........ccddeedZ........ddddddcY........dddcddcY.......ScdccddcYS.......acddddcY........accdddb..........bbccbZ..........UYaaX...........RWYYW..L........TWWWT..R.........OOPN.MQ.........NPPN...........RTVVTOL.........PRUTTPNL.........NQQOM.....",
	"m roupa_fundidor": "....................................................................UXZZaZXUN......OVXZZaaYVQM.....OUXaZaaYUQ......OWZbcccbXR......PVaddddbYR......PYaddddcYP......PZZddddcY.......QZZddddcY.......RZaddddbX........YaddddaY..........ccccZ............bab.............YYW............WXWV............UWUT............QVTP............OTSO............ORQO...........LORRP............NQQO......",
	"m roupa_batedor": "........................................................YY...........WaYaaWQL......QVYaaabXVN......QVZbcaaYUNL.....QVZbdecaXQK.....PVaddffbYQ......PYaddffdYP......PZZdddedZ.......QZZddedca.......RZaegnecZT.......YaemleaYM........aemmjZ..........ahkkgW.........SYciiaO.........SZahgZQ..........XYZZVN...........SXWS............NPPO............PSRO...........QUVVTQ..........MNQQON.....",
	"m roupa_curandeira": "....................................................................UXbbbbYXP......NWYbcbbYXQN.....OWYbbbbYWRN.....OVZbcccaXR......OVaddddbYR......PYaddddcYP......QcgffffeZ.......SgffffffZ.......RZffeeffY........YceddedY..........cccdZ............bbb.............ZZX............YYXX...........SVWVTQ...........PRRO............MPPM............NPPM............NPPM............KNM.......",
	"m roupa_andarilho": "......................................................babbb........Zccccccccb.....babcccddcceb....ccbcddddddee....ddccccdeeeef.....cddbabdef........ecaZZeef........ebbcdsgg........dccdhrjf........Ydcdprpd.........acdppm..........Vccnml.........OUacmld.........VbccllUL........WbcchhUL........TZabbZQ..........ZZaZX...........efgfa.........UZbdeeecXS......KOMQSSSSN..........NQQO......",
	"m roupa_sineiro": ".......................................................................YZZX........LUXaaaZXVN......NUXaaaaYUP......QWZdffecaS......SZbeefecZU......QYaddddcYP......PZeegfdcZ.......QZhffffgZ.......RZffeeffZ........YceeeeeY..........cccdZ............baa.............YZ.............WYY............RUVVUQ...........PRRP............ORRO............OQQN............NPPM.............NM.......",
	"m roupa_armadilheiro": ".........................................................Y..OM.....OUVZZZZVUS......OUXaaaaXVT.......UXZabaZWSM......UYbcccaWP.......UYcdccaWL.......WbddccaW........YbccccaX.......LabccccaY.......WZacdccaXS......SVadcddaY..........cccdZ...........abba............WYZW...........PVXXV...........UWWVT...........WXXWOL..........KOQPN............PQQO............OQQN............LONL......",
	"m roupa_bardo": "....................................................................XXaacbYWO......MXbcdedcXP......UbddeeeddS......cdeeffffeS......dfffggfghU......YgefffgghV......UgefffffhV......UefffffefV......UaggeeffcU.......ZgfeeffZU.........ddeebX..........abcb............WZZX...........RWXXW...........XZZXUN...........POPN............MPPN............PSRP...........PVYYWTM.........PWZYXUQOV..",
	"m roupa_cacador": "......................................................................ZaaZXU.......MVYaaaaXVN......NUXadaaXUO......OVZeeeddXQ......WdiehhiebS......chkhghhfgQ......Xghgfghii.......Tgghfehhf.......RZehjghgb........YcfhffeY..........edddZ...........bbab............YdZ.............XZY...........PTXVWWQO.........RRWWS...........RPTVP............OSSP............NQPM.............NM.......",
	"m roupa_mago": "......................................................................ZZZZW........LUXaaaZXVO......NUXaZaaYVP......OVZbcccaXQ......OVaddddbYQ......PYaddddcYP......PZZddddcY.......QZZddddcY.......RZaedeebY........YaeeddcY..........dcddZ...........aaba............WYYW...........QVXXV...........TWWUR..........PWYYXQN.........RYZZYTR........MSYabbbaWP........MPRRPK...........NQQO......",
	"f nenhuma": "......................................................................................YYZZYU.......LUZZZZZYVO.......TXYYZZXT........RWXXYXVP.........PRSSSQ..........NPPPPO..........PQQQQO..........SSSSSR..........TUUUUS...........VVVV.............VT..............SU.............QSTQ.............RRP.............TTR............PUVT............QWXW............MWWV.............TVU......",
	"f gibao_casca": ".........................................................................Y.........QWZaZZZYWR......SYcddddcZS......UZcddddcZT.......WVXXYXWS........PSVVWVUO........MSUVUUSM........NSUVUUSM........OUWWWWUN........RVXXXWVQ.........PXXXY.............XY..............XW.............QVVU............QSRS............VXYWP...........WYYWS...........UWXWR...........RVXVP............RUR......",
	"f gibao_la": ".........................................................................Y.........QWZaZZZYWR......QWZbbbaZWQ......QXabbbbaWP......OWYYYYYWTO.......QUVWWWUP........LSUUUUSN........MRUUUTSM........OUVVVVUN........RVXXXWVQ.........UXYYXV............YY..............VY............MTVVUP..........PTVVTP..........LTWWUQ...........UWXWS...........TWWVS...........RVWVR............TUSL.....",
	"f couraca_pedra": ".........................................................................Y.........QWZaZZZYWR......QVYaaaaZVQ......QWaabbaaXR......PWYVVVVUR........QTVWWWVR........OSUUUUTO........OTUVVUTO........RVWWWWUQ........RWXXXXWQ.........UXXYXW............VY..............XY.............UVWU............SUVT............VYYWO...........WZZXT...........VXXVR...........RWXV.............SUR......",
	"f capa_charco": ".........................................................................Y.........QWZaZZZYWR......SVabcbaZYT......TXabccbaYT.......SWYZZYVT........PTUVWVUP........LRTTTTRL........MSTUTTRL........NUVVVVSM........LUWXXWS..........UXYXV.............YY..............WU.............QVVU............RVWUN...........VXYWS...........VYYWT...........VXZWR...........QWYVN............TWT......",
	"f manto_sal": ".........................................................................Y.........QWZaZZZYWR......PVYZZaaZVQ......OVYZZZZYWP......MTWXYYZXUM.......OTVVVVTP.........RTTTTRL.........STUTTSL........OUVWWWUL........LUXXXXV...........YXZX.............aZ..............XW.............VWXT...........LSVWUL...........UXXWQ...........UXXWQ...........UXYWO...........RXYV.............VXR......",
	"f couraca_ferro": ".........................................................................Y.........QWZaZZZYWR......QVZbbbbZWR......PWZbbbbaXS......OVXXYXXUTP.......PSUWVVTP........MRTUUTSN........MRUVVUPM........NSVWWWRN........QTXXXWTQ.........TXYYW.............VY..............UX.............UWWU............RTUS............SWWVP...........WYZYU...........WYYXU...........SXYVN............SVS......",
	"f armadura_eco": ".........................................................................Y.........QWZaZZZYWR......QXbceddbZR......PYbdeedcZR.......WUWWWXWT........QUWXXXVR........NRTTTTSM........MRSSTTRN........QTUVVVTQ........RVXXXXVR.........WXXYXW............WY..............XY.............QWWU............QUUT............TXXVN...........VYYWS...........UXXVR...........RVWU.............RTR......",
	"f carapaca": ".........................................................................Y.........QWZaZZZYWR......QVYaabaZWR......QWZbbbbaXS......QVYaaaaXWS.......QUWXXWUR........ORTTTTSO........OTUUUTSN........QUVWWVUQ........SWXXXXVQ.........UXYYX.............WW..............UX.............QVVU............RTTS............VYZXT...........XZaZV...........WYZWS...........SXYWN............UVS......",
	"f couraca_brasa": ".........................................................................Y.........QWZaZZZYWR......QVYaaaaZVQ......QWaabbaaXR......PWYVVVVUR........QTVWWWVR........OSUUUUTO........OTUVVUTO........RVWWWWUQ........RWXXXXWQ.........UXXYXW............VY..............XY.............UVWU............SUVT............VYYWO...........WZZXT...........VXXVR...........RWXV.............SUR......",
	"f traje_geada": ".........................................................................Y.........QWZaZZZYWR......QWZbbbaZWQ......QXabbbbaWP......OWYXXYXWTO.......PSVVWVUP........MSUVUUSM........NSUVUUSM........OUWWWWUN........RVXXXWVQ.........PXXXY.............XY..............XW............MSVVUP..........PTVVTP..........LTWWUQ...........UWXWS...........TWWVS...........RVWVR............TUSL.....",
	"f traje_brasa": ".........................................................................Y.........QWZaZZZYWR......PVYZZaaZVQ......OVYZZZZYWP......MTWXYYZXUM.......OTVVVVTP.........RTTTTRL.........STUTTSL........OUVWWWUL........LUXXXXV...........YXZX.............aZ..............XW.............VWXT...........LSVWUL...........UXXWQ...........UXXWQ...........UXYWO...........RXYV.............VXR......",
	"f vigilia": ".........................................................................Y.........QWZaaaaZWR......QVZababZVQ......QWaabbaaXR......PWYXYXXUR........PSUWVVTO........MRTUUTSN........MRUVVUPM........NSVWWWRN........QTXXXWTQ.........TXYYW.............VY..............UX.............UWWU............RTUS............SWWVP...........WYdYU...........WYeXU...........SXdVN............ScS......",
	"f rastreador": ".........................................................................Y.........QWZaZZZYWR......SVabcbaZYT......TXabccbaYT.......TWYZZYWT........QUVWWWUP........LSUUUUSN........MRUUUTSM........OUVVVVUN........RVXXXWVQ.........UXYYXV............YY..............VY.............TVVS...........LSVWUL...........UXXWQ...........UXXWQ...........UXYWO...........RXYV.............VXR......",
	"f quebra_colossos": ".........................................................................Y.........QWZaaaaZWR......QVZabbbZWR......QWZbbbbaXS......QVYaaaaXWS.......QUWXXXVR........NRTTTTSM........MRSSTTRN........QTUVVVTQ........RVXXXXVR.........WXXYXW............WY..............XY.............QWWU............RUSS............VYZXT...........XZaZV...........WYZWS..........NSXYWN..........NMUVS......",
	"f silencio": ".........................................................................Y.........QWZaaaaZWR......QXbceddbZR......PYbdeedcZR.......WVXXXWVS........OTVVVVTN.........RTTTTRL.........STUTTSL........OUVWWWUL........LUXXXXV...........YXZX.............aZ..............XW.............VWXT...........VVUVTUT.........WVYYWUU........WXWZZXUUT.......XXVXXVUVU........YVWXVUWU........YZYYXXV....",
	"f assassino": "...................................................................................NRXZYYYYUO......PWZaZaaZWQ......PWZaaaaZWQ.......UYZaaaZV........SWabaZXT........RXabaZXS........SZaaZZWS........UZZYYYVQ........WWaZZZVQ.........UYZaY............WYYW...........UYZYYV..........UYaaYV..........VcddcYQ.........XcddXO...........UWVV............QVVU.............UVT.............OR.......",
	"f cacador_noturno": ".........................................................................VX........OVXYZZYYVO......PWZaZaaZWQ......PWZaaaaZWP.......VYZaaaZV........SWabcbXT........SZbcdcYS........SZaeecYS........VYdeeZXT........VYefdcWT.........dffcY...........efeYW..........cffcYYV.........fgeZYYV.........ffeZZYT........dhfYWVW..........dcUWVV............QVVU.............UVT.............OR.......",
	"f algoz": "...................................................................................PVWZYYYXVO......PWZaZaaZWQ......QWZaaaaZWQ.......UYZaaaZT........SWZaaZXR........RXZZZZXS........SXZYZZWS........SXYYYYVQ........RWaZZZVQ.........UYZaY............WYYW...........UYZYYV..........UYZaYV..........XbddbYR........QdghhgeZ.........MTWWVO...........QVVU.............UVT.............OR.......",
	"f tecno": "...................................................................................PS......TO......OVXZYZZYVN.......UXYYYYYUL.......SWZaaaYT........RWZaaZXS........RXZZZZXS........SXZYZZWS........SXYYYYVQ........RWZccZVQ.........UYaeY............WZbX...........UYZYYV..........UZaaZV..........XbcdbY..........bfggfcX.........LUWWVM...........QVVU.............UVT.............OR.......",
	"f ceifador": "...................................................................................MVXZYYYYUP......NVXZYZZYVQ......NUXYYYYXVP......MRWYZZYWRO.......PVYZZYWQ........PWYYYYVQ........PWYXYYUP........QWaZbXUO........QVZdbYUM.........VadcYU..........WabaZXN.........YbccbZS.........YbccbZR.........UaccbY...........VWZX............UWVV............QVVU.............UVT.............OR.......",
	"f cavaleiro": "...................................................................................OTXZYYYYVR......PWZaZaaZWR......PWZaaaaZWR......OUYZaaaZSP.......SWZaaZXS........RXZZZZXS........SXZYZZWS........SXYYYYVQ........RWaccZVQ.........UWabY............VZZX...........UYZYYV..........TcgfeV..........QbccaT...........VWVV............UWVV............QVVU.............UVT.............OR.......",
	"f espreitador": "...................................................................................PVXZYYXYVO......PWZaZaaZWQ......PWZaaaaZWQ.......UYZaaaZT........SWZaaZXS........RXZZZZXS........SXZYZZWS........SXYYYYVQ........RWZccZVQ.........UYaeY............WZbX...........UYZYYV..........UYZZYV..........WbcdcYP.........beefebW..........UWWVM...........QVVU.............UVT.............OR.......",
	"f alquimista": "...................................................................................N.......QO......NUXZYZZYVO.......UXYZaaZWK.......SXZaaaYV........RWabaZXT........UZbbZZXS........YZaYZZWS........ZaaZabXR........YaaabbWU........affZZffb........afeYYefc........cgfZYdfe........TebZYZdX.........dYZZYW..........LSXXVR...........RXXVP...........PWWTM............UVT.............OS.......",
	"f feiticeiro": "....................................................................................UXX.....N......MVXYYZZYVN.......UXaaaaZWM.......SWZaaZXS........QWYZZZWR........QWYYZYWQ........RWYXYYVP........QWZZZZUO........QXYZZZVM.........UYYYY............WYZW...........UYZYYV..........WZbbaX..........befffbW.........LVWWVO...........VVVV............SVVU.............UVT.............OR.......",
	"f mitico": "..MSYaaZabbYR.....MSYaaZabbZS.....NSYbbZabbZS.....NSYbbZabbZS......SYbbaacbZT......SYbbabccZT......TYbcabccZU......UXbcbbccZV......XbdeffeecY......XbdefeeecX......VXabaabbYV......VXaaZZaZXU......VWYYYYZYW.......VWXYXYYXV........WXXXXXXV........VWXXXXWU........TUYZYYV..........TYZYYV..........QXZZYT...........VVVV............VVVV............SVVU.............UVT.............OR.......",
	"f roupa_baluarte": ".....................................................................................XYYYZYUN......NXZaaaaZVP.......XZaaaaZVP.......YbcccdcZO.......YbcccccZ........UZaaZZZU........QYYZYZYQ........QXabaaXP........QXZabZYO.........XYaaZX..........WYZZYW...........UXYX............UWWV..Q.........WYYWRNQ.........TVTUPMP.........XZaYVNP........RYZaZWPP........RUWWVROM..........UVU......",
	"f roupa_fundidor": "...................................................................................MVXYYYYYVL......NVXYYZZYVQ.......UXYYZYYUQ.......TYabbbZUP.......TYabbbYU........RYZaaaWR........QXZaaZVP........QXZZZZUO........QXZZZYVN.........UZZZYU............XXW.............WWU............QYZX............NWXV............QXYW............SUWTO...........RWXWM...........NWWV.............TVU......",
	"f roupa_batedor": "...................................................................................QVXZYZYXVO.....LRVZZYZZYVO......QVYaaaYYUN......PSYabbaYTM.......SXaabbYTM.......RYZZaaZS........QXZbbZYS........QXiljZYT........QXhjhaVQ.........Ufihf...........Wgiif...........VaigaW..........TYaaZV...........XZaYS...........RUTT............PUVT............WaaZV..........TYbbXUQ..........KTVUQWd...",
	"f roupa_curandeira": "...................................................................................NUXZaZZZVO......NVYZaZZZVP......LUXZZZZYUP.......TYabbaYTO.......SXbbbbYT........WcbabaaT........bcaaabbR........abaZaaZQ........QYZYZZVN.........UYYYY............XXXX............UWWW............UWWV............RUTR............PTUR............QUUS............PVVT.............UUT.............MR.......",
	"f roupa_andarilho": ".........................................................................XXY.......bbaaabbbZZ.....ZaaaabbbcbZa....bbZaaabbccbZ....ZbaaaZZacdd.......aaZYbcec........baYapoda........aaXaone.........ZZXZmlg..........XXZmlk..........UXZnlk..........VYamlf..........YbcljZQ.........WacccY..........UZbcbX..........TekkfW.........chjkjjhdY.......baZZYXVVR......QQQSWWVP...........SVVU......",
	"f roupa_sineiro": ".........................................................................V.........MUXYZYYXUO......NVXYZYYYUM.......TXYZYYXU........SXabbaZU........TYabbbYV........SbabbaXS........SccabbZQ........RZaZaZXP........QXZZZZVN.........UYYYX............XXXW............TWWU............TWWV............SVUT............RVUV............QWUU............PVVU.............UVT.............QR.......",
	"f roupa_armadilheiro": "...................................................................................MUXYXYYXUQ......NUXYYZZZVR.......UXYZaaZVR.......SXZaaZYTP.......SWZaZZXT........SXZZYYWR........TXYYYYVP.......OTXZZZZWP.......ORXZZZZVO.........UYYZY.............XXX.............WWU............UWWV............YZaYU...........RRRQO...........SVVUP...........SVWUO...........MVVT.............RSO......",
	"f roupa_bardo": "...................................................................................MUYccceZVO......TabcccgeVN......ZbbbccfeVL......adabcccee........cacccbed........babcbbcX........aaababcU........VaaaaacT........SaaaZZYP.........UZZZZY...........YYXX............UXWW............VYXV...........MZaaZV...........SUTT............PWWU............XbdcY...........adfebW..........VbdcaVRW..",
	"f roupa_cacador": "...................................................................................PUUYYZYYVO......OVXYYZZYVO.......VXYZZbYU........YbccccaU........ZbdcdcaW.......acbdcccdZ.......YcbccadcU........accbcdbQ........QaaaaaYN.........UYYYY............WXXX............YXYX............YXXWR.........QRUWWUQ...........VXWVO...........RXVVM...........PWVU.............UVS.............QR.......",
	"f roupa_mago": "...................................................................................NUW...YXUO......NVXYZYYYVN.......TXYZYYXU........TYabbaZU........TYabbbYU........RYZZaaWR........QXZZZZVP........QYbaabWP........QXbabaVN.........UZZZZ.............XXX.............WWV............UWWU............XZZYT..........QaccbX..........XefgfebV.......YdeaYWURL.........SWWVO............VWU......",
}

## Entre a arma e o relevo (m): ela afunda um pouco na roupa, que cede; com capa, o pano dela vai no meio.
const FOLGA := -0.008
const FOLGA_CAPA := 0.028
const COM_CAPA := {"mitico": 0.045}  # trajes que já vêm com a capa
const PONTOS := 900  # de cada arma, para medir
## Até quanto a arma pode deitar para se assentar, para a frente ou para trás.
const TOMBO := deg_to_rad(16.0)

var corpo


## O nó das costas de `quem` (corpo.gd), criado na primeira vez.
static func de(quem) -> Node3D:
	var sk: Skeleton3D = quem._sk
	var no := sk.get_node_or_null(NOME) as Node3D
	if no == null:
		no = load("res://scripts/costas.gd").new()
		no.name = NOME
		no.corpo = quem
		sk.add_child(no)
		sk.skeleton_updated.connect(no._seguir)
		no._seguir()
	return no


func _seguir() -> void:
	transform = quadro()


## Onde ele está com a pose de agora, no espaço do esqueleto.
func quadro() -> Transform3D:
	var q: Vector3 = corpo._pos("Hips")
	var p: Vector3 = corpo._pos("Spine2")
	return _montar(p, p - q, corpo._base("Spine2") * (corpo._b("Spine2") as Basis).inverse(), corpo._base("Hips") * (corpo._b("Hips") as Basis).inverse())


## E com o corpo na pose de descanso, em que as capas foram vestidas.
func quadro_reto() -> Transform3D:
	return _montar(corpo._p("Spine2"), corpo._p("Spine2") - corpo._p("Hips"), Basis.IDENTITY, Basis.IDENTITY)


func _montar(origem: Vector3, sobe: Vector3, peito: Basis, quadril: Basis) -> Transform3D:
	var y := sobe.normalized()
	var x := y.cross(peito.z + quadril.z).normalized()
	return Transform3D((corpo._a_inv as Basis) * Basis(x, y, x.cross(y)) * Basis.from_scale(Vector3.ONE / corpo._k), (corpo._a_inv as Basis) * origem / corpo._k)


static var _relevos := {}


## O relevo do corpo ("m" ou "f") com uma armadura em metros, casa a casa (NADA = vazio).
static func relevo(sexo: String, armadura: String) -> PackedFloat32Array:
	var chave := "%s %s" % ["f" if sexo == "f" else "m", armadura]
	if not RELEVO.has(chave):
		chave = chave.left(2) + "nenhuma"
	if not _relevos.has(chave):
		var r := PackedFloat32Array()
		for c in String(RELEVO[chave]):
			r.append(NADA if c == "." else (CIFRA.find(c) - 20) * 0.01)
		_relevos[chave] = r
	return _relevos[chave]


static func _casa(p: Vector3) -> int:
	var c := Vector2i(((Vector2(p.x, p.y) - DE) / CASA).floor())
	return c.y * COLUNAS + c.x if c == c.clamp(Vector2i.ZERO, Vector2i(COLUNAS - 1, LINHAS - 1)) else -1


## Prende uma arma (Equipamento.nas_costas) e a assenta por cima do que já estiver ali.
func guardar(arma: Node3D) -> void:
	add_child(arma)
	var r := _chao(arma)
	for p: Node3D in arma.get_children():
		_assentar(arma, p, r)


## A armadura ou a capa mudou: as armas se assentam de novo.
func reassentar() -> void:
	for arma: Node3D in guardadas(true):
		var r := _chao(arma)
		for p: Node3D in arma.get_children():
			_assentar(arma, p, r)


## As armas guardadas, da mais antiga para a mais nova. Com `escondidas`, também a do Bardo, que fica ali sem aparecer
## enquanto é a harpa que está guardada.
func guardadas(escondidas: bool = false) -> Array:
	return get_children().filter(func(n): return n.has_meta("arma") and (n.visible or escondidas) and not n.is_queued_for_deletion())


## O que há por baixo de `arma`: as costas, com a armadura e a capa, e as armas presas antes dela.
func _chao(arma: Node3D) -> PackedFloat32Array:
	var m: Node3D = corpo.modelo
	var folga: float = COM_CAPA.get(String(m.get_meta("armadura", "")), FOLGA if m.find_child("Capa*", true, false) == null else FOLGA_CAPA)
	var r := relevo(String(m.get_meta("personagem", "m")).left(1), String(m.get_meta("armadura", ""))).duplicate()
	for i in r.size():
		var onde := DE + Vector2(i % COLUNAS + 0.5, i / COLUNAS + 0.5) * CASA
		if r[i] != NADA:
			r[i] += folga if onde.y < CABECA[0] else CABECA[1]
		elif onde.y < OMBROS:
			r[i] = BRACOS
		elif onde.y < OMBRO[1] and absf(onde.x) < OMBRO[0]:
			r[i] = OMBRO[2]
	for g: Node3D in guardadas():
		if g == arma:
			break
		for p: Node3D in g.get_children():
			_por_cima(r, p.transform * _pontos(p, String(g.get_meta("arma"))))
	return r


## Soma ao relevo uma peça que já está no lugar.
static func _por_cima(r: PackedFloat32Array, pontos: PackedVector3Array) -> void:
	for q in pontos:
		var c := _casa(q)
		if c >= 0:
			r[c] = maxf(r[c], -q.z)


## Assenta uma peça da arma: deita-a até ela ficar o mais rente possível às costas sem entrar nelas, como faria uma
## correia, e a soma ao relevo `r` (a outra do par vai por cima).
func _assentar(arma: Node3D, p: Node3D, r: PackedFloat32Array) -> void:
	var vira: Basis = p.get_meta("vira")
	var meio: Vector3 = p.get_meta("meio")
	var y := vira.y
	var pontos := Transform3D(vira, -y * float(p.get_meta("cabo"))) * _pontos(p, String(arma.get_meta("arma")))
	var eixo := y.cross(Vector3.BACK).normalized()
	var perto := INF
	var deita := Basis.IDENTITY
	for i in range(-8, 9):
		var giro := Basis(eixo, TOMBO * i / 8.0)
		var fora := 0.0
		var perfil := {}  # a cada palmo do cabo, a parte dela mais para dentro
		for q in Transform3D(giro, Vector3(meio.x, meio.y, 0)) * pontos:
			var c := _casa(q)
			if c >= 0 and r[c] != NADA:
				fora = maxf(fora, r[c] + q.z)
				if q.y < OMBROS:
					var k := roundi(q.y / CASA)
					perfil[k] = maxf(perfil.get(k, -INF), r[c] + q.z)
		# os vãos entre ela e as costas, ao quadrado: assim as duas pontas encostam por igual
		var longe := 0.0
		for v: float in perfil.values():
			longe += (fora - v) * (fora - v)
		longe /= maxi(perfil.size(), 1)
		if longe < perto:
			perto = longe
			deita = giro
			meio.z = -fora
	p.transform = Transform3D(deita * vira, meio - deita * y * float(p.get_meta("cabo")))
	arma.set_meta("deita", deita)
	arma.set_meta("onde", meio)
	arma.set_meta("vao", sqrt(perto))  # quanto ela fica longe das costas, em média (m): tests/armas_na_mao.gd
	_por_cima(r, p.transform * _pontos(p, String(arma.get_meta("arma"))))


static var _medidas := {}


## Pontos espalhados pela malha da arma, nos eixos dela.
static func _pontos(p: Node3D, id: String) -> PackedVector3Array:
	if not _medidas.has(id):
		var todos := PackedVector3Array()
		for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh != null and mi.visible:
				var t := Tripo._ate_raiz(mi, p)
				var f := mi.mesh.get_faces()
				for i in range(0, f.size(), 3):
					todos.append(t * ((f[i] + f[i + 1] + f[i + 2]) / 3.0))
					todos.append(t * f[i])
		var r := PackedVector3Array()
		for i in range(0, todos.size(), maxi(1, todos.size() / PONTOS)):
			r.append(todos[i])
		_medidas[id] = r
	return _medidas[id]
