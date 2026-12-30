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
	"m nenhuma": ".......................................................................ZZZX........MVZaZZZYVN.......UYZZZZYU........SXYZZZXU........QVXYYXWS........PUXXXXWR........RVWWWWUR........VWWWWWWT........XXXYXYXV..........YYYYX...........ZZZY............ZZZZ............XZZW............WXWW...........PTUUS...........MRRRR...........LVWWUM..........QWXXVO..........SYZZXP..........TYZYXP.....",
	"m gibao_casca": "...................................................................PWZaaaaZWP......OVZZaaaYVN.......UVXZeedZ........XbefgfdX........VZcccbXU........VZaaaaZV........WZZaaaYV........VZZZZZYW.......QYYaZZZYW.......RRVaaaaYX..........aaaZ............aaaZ............abaa...........VaaaaU..........UZZaZS..........TWXXVQ..........SUWVUR..........UYXXVS..........XZaYYU.........OWZZZXT.....",
	"m gibao_la": "...................................................................PWZaaaaZWP......OVZZaaaYVN.......UYZbaaYV........TYZaaZYV........SWXYYXWT........SWaabaXS........TZabaaYS........VYaaZaYT........XaaaaaZW.......TWXbbbaZX..........abbaZY..........abbaZ...........abbaV..........WZaZYQ..........WXXXWV..........UTSSTL..........UYYYXQ.........PWZaZZW.........OUYZZYWP.........OVWWVVQ....",
	"m couraca_pedra": "...................................................................PWZaaaaZWP......OVZZaaaYVN.......UYZaaaYV........UXZZZZXT........RVXYYXWS........PUXXXXWR........SVWWWWUR........XacccbbV........accddccY........addddccY.........YbcccaY..........bccbZ...........ZabaU...........YXWXQ..........UUUUTP..........TWYXVQ..........VYZYXT..........UYaYWS..........RXaXVQ..........OVZWU......",
	"m capa_charco": "...................................................................PWZaaaaZWP......OVZbccbZVN.......UZbccbZU........UYbccbZU........RVXYYXWS........QUXXXXWR........SVXXXXVS........VWYYYYXU........XXZZZZYW.........YZZZZZ...........aaaZ............abaa............YaZZ............WXXX..........RUXXXVSN........PVWYYXUP.........QUWVTQ..........PUWWTP..........PWXXTN...........VWVT......",
	"m manto_sal": "...................................................................PWZaaaaZWP......OVZZaaaYVN.......UXabcbaW........UYabccaX........UXabccbX........RUXXXXWT........SVWXXYWS.......LXYYYYYXW........aZZZZZZY.........aaaaZZ..........YbaaaZ...........abaaZ...........ZbbY...........RZYXX...........RVVVTN..........SXZZVP..........TYZZWQ..........SWYXVP..........QWXXUN...........VWVT......",
	"m couraca_ferro": "...................................................................PWZaaaaZWP......PVZZaaaYVO......OVYZaaaYWO......NUXZaaaZWO.......TWXYYYWT........RUXXXXWR........RVdefdVS........WbdeedbV........YZaccbaX........YabbcaaY..........abbaYY..........abba............ZabZ...........RYZZYV..........SVWWUS..........VYaaYU..........TWXXVS..........UXXXWS..........UXZYWT..........RVYXVQ.....",
	"m armadura_eco": "...................................................................PWZaaaaZWP......OVZabaaaWN......NVZabbbZW.......LVYYZZZXV........RVXYYXWS........QUXXXXWR........SVXXXXWR........VYXYYYXT........YZZbaZZX........WabccbaX..........ccccaZ..........bccb............Zaaa............YZaY...........TUUUUP..........SWYXVR..........TXYYWR..........VYZZYU..........WYaZYU..........SXYYUQ.....",
	"m carapaca": "...................................................................PWZaaaaZWP......OVZZaaaYVN.......UYZaaaYV........TXaaaZYV........RVXYYXWS........PUXYXXWR........SVYaaZWS........WXZbaZYV........YZbccbZX........YabccbaYU........abccbaZ..........bccaZ...........ZbaZ............YYYY...........QUWVUN..........NRRQRM..........RWXYWSM........MVZaZYVO.........TXYZXT..........SWXXWQ.....",
	"m couraca_brasa": "...................................................................PWZaaaaZWP......PVZZaaaYWQ......QVXZaZZYWR......NUXYZZZYW........RVXYYXWS........RUYYZYWS........UYZZZYYT........VXYYYYXV.......NXZZZZZZX.......TXbbaaaZYU.........bbbaZZU.........ZcbbZ...........XcbY...........RXabX...........WYZYXV..........TUWUTS..........SWYXUR..........TXZYWT..........UYZZXT..........TWYZWR.....",
	"m traje_geada": "...................................................................PWZabbaZWP......OVZaaaaZVN......NUYabbbZV.......KVYabbaZW........RVXYYXWS........QUXYYYWR........TWXYYXWT........XYZaaZXW........YabbabZX.......TZbcccbaY.........bbccbaZ..........cccba...........bbbaX..........YaaaZX..........UWXWVT.........LUXXXWT.........NVYZZXU.........NVZZaZV..........WZaaYV..........UYaZYS.....",
	"m traje_brasa": "...................................................................UWZaaaaZZW......XZZZaaaZaX......YZXXYZYZbX......WYXYZZZZaX......VYWXYYXWVS.......WZbZbcbW........XacddcaW........ZbcddcbX.......UaccccccZV......WacddccbZV........accccbZ..........cccca...........abbaW..........XYYYXU..........UVWVUS.........PWXZZXVO........QXZZZYVM.........UYYYXU..........TXYXWS..........QWXXVQ.....",
	"m vigilia": "........................................................aZ.........PWaccbbZWP......OVZbbbbZVN.......UZaaaaYV........UXZZZZXT........RVXYYXWS........PUXXXXWR........RVdefdVS........WbdeedbV........YZaccbaX........YabbcaaY..........abbaYY..........abba............ZabZ............YZZYV..........PVWWUS..........VYaaYU..........TWYXVS..........UXgXWS..........UXgYWT..........RVfXVQ.....",
	"m rastreador": "...................................................................PWZaaaaZWP......OVZbccbZVN.......UZbccbZU........UYbccbZU........RVXYYXWS........RWaabaXR........TZabaaYS........VYaaZaYT........XaaaaaZW.......TWXbbbaZX..........abbaZY..........abbaZ...........abbaV..........WZaZYQ..........WXXXWV..........VXZZVR..........TYZZWQ..........SWYXVP..........QWXXUN...........VWVT......",
	"m quebra_colossos": "........................................................aZ.........PWaccbbZWP......OVZbbbbZVN.......UZaaaaYV........TXaaaZYV........RVXYYXWS........QUXXXXWR........SVXXXXWR........VYXYYYXT........YZZbaZZX........WabccbaX..........ccccaZ..........bccb............Zaaa............YZaY...........TUUUUP..........ORQQRN..........RWXYWSM........MVZaZYVO.........TXYZXTM.........SWXXWQK....",
	"m silencio": "........................................................aZ.........PWaccbbZWP......OVabbbbaWN......NVZabbbZW.......LVYYZZZXV........SVXYYXWT........TYaYbbaW........XacddcaW........YaccdbaW.......UYbcZcbbYV......VXYcZcbbZU.........bccaaZ..........bccbZ...........YZaZV..........VXYYWU.........TTUVWUWU........UUUWUVWW.......UUUWYXUWXW......UUTXZYWWXX......USUYZZXVXX......VUVWYZWWXX...",
	"m assassino": "...................................................................LVZZaZZYUP......SYbcddcbYSK.....SYbdddecXSM.....QYceggfdZSN.....PYceggfdZSN.....NXdgggfdaS......QafggefdaS......ScffededaR......UceedcdcZQ.......adefggbY.........YdegfZ..........YeeecY.........UZccdbYS........VZbccaYT........WabbbaYU........YcdddcaW.........VYZXWU..........QYZXVT..........PWXXVS..........LVWWT......",
	"m cacador_noturno": "...................................................................LVYZZaZYS.......SYbcdccbYS......RYbddeecYS......RYceggfdZT......PYcggggdZS......NXfggjhfaR......RcfggkhfaQ......TcffillebR......YcdflljdbQ......WadimlhbY.........flmkfZ..........jlkidY.........WljjdbYS........llhdcaYT........klebaaXP.......kljbZZZU........TkgZYYVS.........XWXYYVS.........KTWXXVR..........LVWWU......",
	"m algoz": "...................................................................MWZaaYYZWT......TYbddddcaV......SYcddeecYV......LYceggfdZR......NYcefffdZO......KXdffffdaP......QaeffefdaP......SbeeededaQ......TadedcdcZQ.......adefggbY.........YdegfZ..........YeeecY.........UZccdbYS........VZbccaYT........WZbbbaYU.......TaddeedbXP.......cfgggfea.........VYZXWV..........PWXXVS..........LVWWT......",
	"m tecno": "...................................................................PO..WW..UT......RWabbbbaYT......OWaccdeaXQ......NYcfggfeZO......NYdfggfdZO......NXdffffdaP......QaeffefdaP......SbeeededaQ......TadedcdcZQ.......adeedebY.........YdfhfZ..........YcefdY.........UZccdbYS........VZbccaYT........VabccbZU.......OXcdddcaWO.......befffecZ.........VYZXVU..........OWXXVS...........VWWT......",
	"m ceifador": "....................................................................VYaaaaZVM......PXabbcbaXP......OWaccdcaYQ......LXbdeeecYP.......WbdeedcY........XceeeecX........YdeedecY........ZcddcdcY........ZcedcebX........YbfgdgaV........WaeggeZU........XZcdecaV........ZdeeecbY........XceeedcZ........UbcdddbW.........VbccbZ..........SZZXWU..........QZZXVS..........OXXXVS..........LVWWU......",
	"m cavaleiro": "...................................................................LUZbbZZaWP......SYbddddcZT......SYcdeeecYT......MYceggfdZR......OYcefffdZP......KXdffffdaP......QaeffefdaP......SbeeededaQ......TadedcdcZQ.......adefggbY.........YdegfZ..........Yfffhd.........UbpqrroU........VamnondT........QaeiigbP.........TXZZZW..........RYZXWT..........QYZXVT..........OWXXVS...........VWWT......",
	"m espreitador": "...................................................................LVZZZZZZV.......SYbcddcbYS......SYbdddecXS......QYceggfdZS......PYcefffdZR......NXdffffdaR......QaeffefdaP......SbeeededaQ......TadedcdcZQ.......adeedebY.........YdfhfZ..........YcefdY.........UZccdbYS........VZbccaYT........WZbbbaYU.......NadeeedbY.........XeffXVO.........SZZXVS..........PXXXVS..........LVWWU......",
	"m alquimista": ".......................................................................WaZYW.......MVZbbbbZWP......NWabceebYR......LYceggfdZS......NYcgggfdZS......KXfgggfdaR......ScfgfefdaQ......UdffededaQ......adeffffeZQ......aadggffeb........Zmkfeehg........aljedeif........Wmjcceii........dkhcbdhe........aifaaafb.........ZZZZZW..........WZZXVT..........SZZXVS..........PXXXVR..........MVWWU......",
	"m feiticeiro": "....................................................................TWWWW..........PWZbbcdcZO.......XbeeeecZS.......YceffedZQ.......XcefffdZL.......YceeeedY.......KZdedeedX........addcdddX........ZceddecX........YcffeeaX.........YedccX..........YdcbbX.........UZbbbbZS........WZbcbbYV.......PbefggfdZT........VXZaZVQ.........RYZXVS..........QYZXVT..........PWXXVR...........VWWU......",
	"m mitico": "..RTUVXZZXWVVS....RUVWYaaYXWWS....QUWXZaaYYXWS.....UWYabbaZYXS.....UXZbccbaZWP.....UYadddcbZWL.....UYbeeefcaW......WbdfgggfcY......WadfggfecY......SYdeffedZV......SZdefeedZ.......SadeededZ........acddddcY........ZccdccbZ........abccbbaZ........aabbaaZZ........WZcccbZY........VabccbYW........SabcdbbY.........WZbbZV..........UZZZYS..........UZYYYP..........NXXXWN...........VXWU......",
	"m roupa_baluarte": "......................................................................ddedbY.......OaceefecaQ......SadefggfXQO.....UcegghgfdR......VceggggfdR......SbdffffdZO......LcdfeffdZP......OcdeeeedZQ......KbdeeefdXQ.......adeffedY........YceeedcZ.........bddccaY.........ZbccbY..........WZaaZV..........VYYYXU.SV.......OTRRSN.SQ.......LVWWUM.T........ZbdcaWQS.......PZbddaYPP.......NTXZYXTQS...",
	"m roupa_fundidor": ".........................................................Z.........KXZbbcbYXP......PXZccdcZXR......PWZccdeaXS......PZcefffdaS......PZdfgggeaS......SZeffggdaR......TZefeffdZQ......SZdedefdYR......MZdeeeebYQ.......YdefedcY.........beedcb...........dccb............acba...........PZbbYQ..........PTbaT...........MUbaT...........LVZYUM..........RWXXVQ..........SYZZXQ..........TXZYXP.....",
	"m roupa_batedor": "....................................................................UYcccbaWN.....MSYZccdcaWR......SYZdcdcaWQ......RYdggffdaQL.....RZdghhgeaR......QZefhhhdaR......QZefehgeZQ......QZdfdffebT......OZdfhofebV.......YdgomgeaV........bflnlb..........billib.........UaejkdZU........SZbeebZT.........YabbaYQ.........PTSTUP..........LVWWUM..........RWXXVQ..........XcdcaU.........TadddcYQ....",
	"m roupa_curandeira": "......................................................................dcedZZ.......OabdceeaaR......QaaddeeaZS......PYcefffdaS......PZdfgggeaS......RbdghhgeZQ......TehhhghhaR......WhhggghgeS......TaggffggYQ.......ZdfedeeY.........YedccY...........ddcb............eeed............abdbV..........TVXXVT..........PUWVSP..........OTWWTN..........OVXXVO..........NWXXVN...........VXWU......",
	"m roupa_andarilho": "......................................................d..dc........adeeeeeddQ.....bbcdefffddd.....cbdfffgggeed....edeffefggfd......dfeddefgg.......ffdeeeheg.......gfeefhwhhb.......ffegguge........dfdbjtje.........ccdsrp..........Ybdrqo.........VXbdqpnR........YceemojX........XbdekhhY........UacdeeaV.........QdabaU..........LmeZXW........djlnnnmkg......SWZYabbaZaaP.......TXZYXQ.....",
	"m roupa_sineiro": "........................................................ba..........XaXXdcXXP......OXabaddZXP......PXZbbdcZWO......RZdghhhgcS......TbfghhgfcV......TadggggeaT......SbggiifdaR......TgjhhhhjeT......MagggfggdQ.......ZefeefeY.........bedcdb...........dedc............dddb............abba...........UVWWVU..........RWWXUP..........PXWYWO..........PXXYXO..........OWXXVM...........VXWU......",
	"m roupa_armadilheiro": "...........................................................PP.......VZcacbYVS......OWZcbdcZXU......OWZcbdcZWT......OXceeffdZR......NYceggfdYP......OYcgggfcZP......LZdfgfeaYP......ScdeeeeZYQ......XcdeeedaXQ......ZadfeeecY.........Yeecdc...........ccbbZ...........baaZV..........RaYYXS.........LVYYYXU..........YZZaYW..........STYUSQ..........TWYYVR..........RXYXVQ..........QWYXVO.....",
	"m roupa_bardo": "....................................................................aadcedaZR......PaeffgffZS......XdeggggggZ......fdghhhhghg......ffhhiiighf......dhhhhiiggZ......dhhhhhhggU......aighgghheU......XghhgfgheS......Wbggfefgc.........dfeeddP..........dddb............bcca...........SZbaYT.........OYabbaXR.........PTSTTP..........LVWWUM..........RXZYVS..........Yfggfa.........Udhjjhea....",
	"m roupa_cacador": "........................................................aZ..........XZbbcbYXP......PXZccdcZXP......PXZchdcZWP......PYchhhghaQ......YffikkkhaR......fjlijjjhiU......ghjjhhillV......YhhihgihhU......OggijhjhYQ.......YghihhfY.........Yggede...........efdcb...........cddbX..........YacdcVN........SVWWWWS..........TWYYUR..........TXZdUS..........QXZZUS..........NXYYVR...........VXWU......",
	"m roupa_mago": ".......................................................................ZdcX........MXZbaddZXM......OXZbbddZWN......OYcefffdaP......OZdfgggeaQ......QadggggeaQ......SacgfffdZQ......RabffefdYR......MacggffeZQ.......ZdffdfcY.........bedcdb...........dcbb............aaca...........SYYZXT..........VXYYXU.........QZaaaZXS.........abbbaZV.........gijjiheY.....MYdaaabaZXU........TXZYXQ.....",
	"f nenhuma": ".......................................................................................ZZaZ........MVZZZZaYVO.......SXYYYZXT........RVXXXXVR........KRTUUUS..........QTTTTR..........RSSSSQ..........TUTTTS..........VVVUUS...........VVVV............VWWV............UVVU............SSSR............QRRQ............TXYVR...........VYZYU..........TWbcaV..........QXbbaW...........XaaZW.....",
	"f gibao_casca": ".......................................................................ZaaZ........RXaaaaaZXR......OWZZZaaZWO.......UWYZcdda........XcffffdY........UZbccbUS........SWWXXXWQ........RVWWWWUP........RVVWWVUQ........SVWWWWUS........TWWWWWUT..........WWWW............VYYX............XXYW............VWWUN..........OVXXWT..........QXZaXUM.........TabcaY..........UabcaX..........SXYXXWN....",
	"f gibao_la": ".......................................................................ZaaZ........RXaaaaaZXR......OWZabaaZWO.......VYZbaZYV........RXYaaaYT........LRTUUUT.........NTXXXWU.........PVWXWWT.........QVWWWVU.........SWXWWWVN........UWXXXWV...........XXXXT...........WXXXR...........WWWVO...........UVUUP...........WZZWS..........TabbaY..........UYbbaYT.........SWYZXXS.........LSWXWTN....",
	"f couraca_pedra": ".......................................................................ZaaZ........RXaaaaaZXR......OWZaaaaZWO.......UYaabaZV........SWWWZWVS........KRTUUUS..........QTTTTR..........RSSSSR.........QXYYYYXL........TYYYYYXS........TXXYYXWS..........XYYXU...........VXYX............TTTT............VYXXS..........QXaaZV..........SYacZV..........RWZcYU...........UZbXR...........PWaU......",
	"f capa_charco": ".......................................................................ZaaZ........RXaaaaaZXR......OWabdaaZWP.......UZbddcaVM.......TYbccbYU........KRTUUUS..........QTTTTR..........RTTTTR..........TVVVVT..........VWWWWT...........WWWW............XXXW............VWWV...........NTWYTQ.........PVYZaYWQ........MTWXXVTM.........OUYYWR...........VZZXQ...........VYZWP............VXT......",
	"f manto_sal": ".......................................................................ZaaZ........RXaaaaaZXR......OWZZaaaZWO.......SWabcbbX........QWacccbX........NTYabbXT.........QTTTTS..........STTTTR.........STUVUUU..........VWWWVT...........WXXW............WXXV............VWYU............TVVU............VZaXP..........PYaaZU..........PXZaYT..........OVZZYS...........TXZXP............XZW......",
	"f couraca_ferro": ".......................................................................ZaaZ........RXaaaaaZXR......OWZZaaaZWP.......UXZaaaYVO.......TXZaaaYVM.......MRTUUUS..........RTTTTR..........UYZZYU.........QVXXXXU.........SVWXWWVO.........VWXXWVQ..........WXXWU...........VVWVQ...........UUUUO...........YabaV..........RYaaYV...........WZZYU...........YZbZW...........XZbYU...........SWZVS.....",
	"f armadura_eco": ".......................................................................ZaaZ........RXaaaaaZXR......OWaabbaaWO.......WZbbabZX........TXWWWWVT........KRTUUUS..........RTTTTR..........STTUTR.........QUVWWUTO........SVXYYXVS.........WYYYXVT..........XYYYU...........UXYW............SWVU............TWXVP..........QXZaYT..........SYbbaX..........TZbcaX..........TYabZV...........SXYVP.....",
	"f carapaca": ".......................................................................ZaaZ........RXaaaaaZXR......OWZZaaaZWP.......UXabbaYVM.......QVYZaZXS........KRTUUUS..........RTWWTR..........UVWWVT.........RUXXXWU.........TWXYYXVR........TWYYYXVT..........XYYXT...........VXXW............TUUT............QSRS............UXZXT..........QYbbaXR.........SZabaXP.........QXaaZVN.........MTXYWRL....",
	"f couraca_brasa": ".......................................................................ZaaZ........RXaaaaaZXR......OWZZZaaZWO.......UXYYZYXV........SVWWWWVT........ORTUUUSP........NUWWVVTN........PUVVVUTN........QUUVUUTP........TVWWWVVT........UWXXXXVT..........WYYXU...........VYYV............TXXV............UVVUQ..........OWYYXT..........QXabYV..........QYbcaX..........PXacaV...........UYaXS.....",
	"f traje_geada": ".......................................................................ZaaZ........RXaaaaaZXR......OWZbbbaZWO.......UYabbbZW........UYaaaaZW........KRTUUUT..........RUUUUR..........TUVVUS.........RVWWWWUK........TWYYXXVS........UXYYYXWT.........WYYYYV...........XYYWR...........VWWVO..........MWZYXU..........TYaaZWN.........TZbbbWN.........TabcbY..........QZbcbY...........WaaZU.....",
	"f traje_brasa": ".......................................................................ZaaZ........RXaaaaaZYS......SYZZZaaZZU......SYYXXYWZZU......QXXVWWWYYS.......STTUUUSS........SWZZZZXQ........SXYZZYWR........UXYYYYWT.......UUXYYYYWU........UXYYYYXU.........WXYYXV...........WXXWR...........UVVTO..........OWYZYT..........VZbbaXQ.........UZaaZWN.........OYaaZW...........WZZYV...........TYZWT.....",
	"f vigilia": ".......................................................................Zabb........RXbccbbaXR......OWaabbbZWO.......UYaabaZV........SWWWZWVS........KRTUUUS..........RTTTTR..........UYZZYU.........QVXXXXU.........SVWXWWVO.........VWXXWVQ..........WXXWU...........VVWVQ...........UUUUO...........YabaV..........RYaaYV...........WZgYU...........YZhZW...........XZhYU...........SWgVS.....",
	"f rastreador": ".......................................................................ZaaZ........RXaaaaaZXR......OWabdaaZWP.......UZbddcaVM.......TYbccbYU........KRUUVUT.........NTXXXWU.........PVWXWWT.........QVWWWVU.........SWXWWWVN........UWXXXWV...........XXXXT...........VXXXR...........WWWVO...........WZaXR..........PYaaZU..........PXZaYT..........OVZZYS...........TXZXP............XZW......",
	"f quebra_colossos": ".......................................................................Zabb........RXbccbbaXR......OWaabbbZWP.......UXabbaYVM.......QVYZaZXS........KRTUUUS..........RTTTTR..........STTUTR.........QUVWWUTO........SVXYYXVS.........WYYYXVT..........XYYYU...........UXYW............SWVU............QQQS............UXZXT..........QYbbaXR.........SZabaXP.........RXaaZVO........PPTXYWRNM...",
	"f silencio": ".......................................................................Zabb........RXbccbbaXR......OWaabbbaWO.......WZbbabZX........TXWWWWVT........PRTUUUTP........PWZZZYXP........SXYZYYWQ........TWYYYXWS.......TUVVYYXWU.........VWYYXWU..........XXYXU...........WWWUS...........TUUTUU........WXWTTSVVT.......XXWYYXVVV.......YXXabYVVV.......YYYbcaXWW.......ZZXacaVWX.......ZaWYaXSXX...",
	"f assassino": ".....................................................................XYYXYX........NVYZYZZZWR......QWYZZZaZXQ......RWZabaaZXQ......PUYabbbZVQ......NTYbcbbZWQ.......UacbaaZUO.......VabZaaYUM.......WZZZZZYSL......TWYZeaaXR.........WdeaaX..........VbcbZU..........UYaaZT..........UXYXWU..........YabaaXQ.........UXYZYV...........WZZYV...........WZZYT...........UZZXR............VXU......",
	"f cacador_noturno": "...................................................................P...X..XW.......RWYZZZZZWR......RWZaZZaZXQ......RWZabaaZXQ......QUYabcbZVQ......OTYbcdcaWR.......UabcdcaV........WabedbZU........WZdedZYU........VbefeaXT........PdffdaX.........XffecZU.........dfebbZT.........fgdYXWS........bgfYXXWS.........gfXZZYU.........bcWZZYV..........LWZZYT...........UZZXR...........PVXU......",
	"f algoz": "...................................................................M..YY..YTS......SWYZZZZZWS......SWYZZZaaYS......SYabbbbbYS......PVZabbbZVP......NUYabbbZVM.......UYaaaaZU........VYaZaaYU........UYZZZZYS........UYZeaaXR.........WdeaaX..........VbcbZU..........UYaaZT..........UXYXWU..........XabbZWP........VcefedaW.........LWZZYV...........WZZYT...........UZZXR............VXU......",
	"f tecno": "...................................................................................QWYZZZZZXQ......QWYZZZZZWQ......NVYZZZZYVO.......UXabbbZVO.......UYabbbaWN.......UYaaaaZU........VYaZaaYU........UYZZZZYS........UYZZaZXR.........WdeaaX..........VbcbZU..........UYbbYT..........UXYYWT..........WabbZWR........RbdedcZV.........LXZZZV...........WZZYT...........VZZXR............VXU......",
	"f ceifador": "........................................................................XYYVP......RWYZZZZZWS......QWYZZZZZWQ......OVYZZZZYVP......MVXaaaaZVP.......TXZaaaZVN.......TXZZZZXT........TXZYZZXR........TXZYYYX.........SYdabcW..........XcbbcW..........WaaZZVN........RYZaaYWQ........LWZaZYWP.........VYZZYU...........WZZYU...........WZZYV...........WZZYT...........UZZXR...........PVXU......",
	"f cavaleiro": "...................................................................M..Y...XWO......TWYZZZZZWR......RWYZZZaaYSK.....RXaabbbbYS......NVZabbbaWQ.......UYabbbZVM.......UYaaaaZU........VYaZaaYU........UYZZZZYS........UYZdaaXR.........XeecaX..........ZllnbV..........UkkkjV..........TdfeeV..........PXZZXU...........XZZXV...........XZZYV...........WZZYU...........VZZXR............VXU......",
	"f espreitador": "......................................................................YYXYYRM......NWYZZZZYWQ......QWYZZaaZXQ......RWZabaaZXQ......PUYabbbZVQ......OTYabbbZWR.......TYaaaaZU........VYaZaaYU........UYZZZZYS........UYZZaZXR.........WdeaaX..........VbcbZV..........UYbaYU..........UXYYXU..........WabbZWP........PacccbYO..........XZZYV...........WZZYT...........UZZXR...........PVXU......",
	"f alquimista": "........................................................................YYY........QWZZZZZZWR......PWYZZaaZXR......MUYZZaaaXR.......TXabbbZVQ.......TYbcbbZWR.......VabbaaZU........XaaZaaYU.......UXaddbbZT........WbdecceX........aggcbggc........dhgbafge.........gfbaegd.........fbYZZeX.........WXXXWW..........SWYZZU...........XZZZV...........VZZYU...........VYZXR............WXU......",
	"f feiticeiro": "...................................................................................RVYZYZZZWQ......PWYZZZZZWQ......LVYZbbbaXR.......UYabbbZVQ.......TYabbaZVN.......TYaaaZYT........UYZYZZXS........TXYYYZW.........TYaZZZW..........XYZYYV..........UYZZYT..........UXaZXT..........VYZYXU.........TacccaY..........LWZaYV...........XZaYV...........WZZYT...........UZZXR............VXU......",
	"f mitico": ".NQSUWWWYYXVTTT..MQSVXXXYYYVUTO...QTVXYXZZYVUT....QTWYYYZZZWVT....QUWYZZaaZWVT.....UXZZaaaZXVT.....UXZaaaaaXVP.....UXZabbbaXV......TYbdddddbX......UYbddeedbX......RWZaabbaXR.......WYaaaaaW........WZZZZZYU........VYZZZZXU........VXYYZYXU........VWYZZYWU.........WXaZYV..........ZYaZXX..........VYZZZV..........MYaaZV...........YZaZW...........XZZZT...........UYZXR............WXU......",
	"f roupa_baluarte": "...................................................................................PXaaabbaWQ......PXaaabbaWP.......XaaabbaUP.......WbcdddcYO.......XbddddcZ........VZaabbaV........UZaZaaZT........TYZZZZYS........TZadaaYR.........YZccZX..........WYbaYW...........XaaXM...........WXWVN...........VWVUL.OO........VXYVR.M.........adedZ..........YcefdZWM........VZbbaWRO.........XaaZW.....",
	"f roupa_fundidor": "...................................................................O.......PQ......PWYaZaaZWQ......QWYaZaaZWQ......OVXZZaZYUQ......NUZbcccaXQ......NVZccccbYN.......UYbabbZW........UYaZaaXU........UYZZZZWT........TYaaaaVO.........UZZZZV...........YZYY............WabX............UZbZ............TYaY............UZZYS..........PWZZYU..........TWbcaV..........QXbbaW...........XaaZW.....",
	"f roupa_batedor": "..................................................................................NRWYbabbZWQ.....MRWYbabbZWP......RVZabaaYVP......QVZbcccaXO......MVZccccbYN.......UYbaccZW........UYabbcaV........UYgihbYV........TYfhhaXT.........YcffdV..........XdggbU..........VYgdXT..........TXXXWT...........WXWVR...........UXYVR...........VYZYU..........Taefeb..........YdffcbW.........QXaaZWTW...",
	"f roupa_curandeira": "...................................................................................QWZccccZXR......QWZccdcZXR......OVYbbcbYWQ......NUZbcccaWQ......MVZbcccaXN.......YccbbcZV........cdccccbU........XccbbbaT........TaaaZaZQ.........XYZZYV...........YZZX............YbaY............VWWVN..........LTWWUN...........UXXVO...........VYZXP...........VZZYR...........UZZXR............WXV......",
	"f roupa_andarilho": ".......................................................bbb...........bdcccb........QacccccbaR......ZZbcdddcaa.....aaZccddddba.....YbaccbbddcZ.......bcaZcdfS........ccZanme.........caYZmld.........bZYZjje..........XXZkjh..........UXZkjh..........VYZkiXL........RYZahgWP.........WYZZZVN.........UXaaYU..........XgoocY.........hlnnnmlid......ZedddcbZWUP.....TUUXbbaWR..........XaaZW.....",
	"f roupa_sineiro": "......................................................................ZZaaYVM......QWZababYWQ......PVYaabbZWP......LUYZaaaYVM......MUZcdcdbWP......NWZccddbXQ.......UYbbcbZV........VedbbcbU........UccabbaS........TaaaaaYQ.........XZZZYV...........YbbX............XbbX............VXWVN...........VXYXP...........XZaZQ...........YZaZS...........WZaYR...........UZZYR............WXV......",
	"f roupa_armadilheiro": "...................................................................................PWYaYbbZWQ......PWYaZbbZWT......LUXZYaaZWT.......TYabbaYVQ.......TYbbbaYU........TYbbaaYV........UZaZZZXT.......TWYZbaZVR.......TVYZbaZWR.........WYaaYV...........XZZX............WaaW............UVVT...........OWXXVS..........NTTUSQ..........QWZZYU..........OWaaZU...........WZaZU...........RWWVP.....",
	"f roupa_bardo": "........................................................................cc.........QYYacdcZXQ......UabcdeedbR......ZcbcdddddR......bdbccddeeR......QabcddddYO.......abdccdcXN.......ZccbccbV........WccbbbaU........UbbaaaaS.........YaaaZY...........YaaY............XaaX............VWVUQ..........SXXXVQ...........UXYVR...........YaaZX..........Thijjhc.........chlmljfX........YdhigfeVRW.",
	"f roupa_cacador": "......................................................................aaaZYV.......RWZbaaaZWR......PWYaaaaZWQ......LUYaaaaYUO......OZabdddaWO......MZedddddYN.......bdgfeeec........bdeedeea........bccddecZ........TcbbccbP.........YZccZZ...........ZcbZ............aabY...........WXXXaW..........KSYYdV...........WYddS...........XZaaS...........XZZYS...........UYZXR............WXV......",
	"f roupa_mago": "...................................................................OSZaZaaYVQ......RVZZbbbZWQ......PVYaaabYWP......NUYZaaaYUO......MTZbcccaWO......MVZccccbXN.......UYbabbZV........UYaZaaXT........UYbabbWS........TYcbbcVQ.........XZaaZY...........XZaX............WaaW............UVUU...........NWXXVR..........UZaZYX..........bjkkjifb.......cggecbZXR.......MUXbbaW...........XaaZW.....",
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
