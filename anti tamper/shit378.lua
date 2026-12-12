local y = {}
    local function k (u) if y ~= nil then
    y [# y + 0B1] = u
  end
  ;
  return u
end
  local z, U = pcall ( function ()
      local u = function (a8, a9) if type (a8) == "string" then
        local ba = getfenv () [a8] if type (ba) ~= "table" then
        error ()
      end
        local bb = ba [a9] if type (bb) ~= "function" then
        error ()
      end
      return bb
    end
          local a_ = {} for ba, bb in pairs (a8) do if type (bb) == "string" then
          a_ [# a_ + 1] = bb
        end
      end
      table.sort (a_)
        local a8 = a_ [a9] if a8 == nil then
        error ()
      end
      return a8
    end
    local aa = u ("string", "char")
    local ab = u ("table", "concat")
      local ac = function (a8, a9, ...) return a8 [a9] (a8, ...)
    end
    local ad
    local ae = u ("Vector3", "new")
    local af = u ("CFrame", "fromEulerAnglesXYZ")
    local ag = u ("math", "floor")
    local ah = u ("math", "acos")
    local ai = u ("bit32", "bxor")
    local aj = u ("bit32", "lshift")
    local ak = u ("bit32", "rshift")
    local al = u ("bit32", "band")
      local function am (a8, a9, a_)
      local ba = {}
      local bb = 0x1
        local function bc (bd, be)
        local bf = 0b0;
        local bg = 0;
              while true do if bb > a9 or bg > bd then
              error ()
            end
            local bh = a8 [bb];
            bb = bb + 0X1;
              if bg == bd and bh % 0B10000000 > be then
              error ()
            end
            bf = bf + (bh % 128) * (0x2 ^ bg);
              if bh < 0b10000000 then
                if bg > 0 and bh == 0X0 then
                error ()
              end
              return bf
            end
            ;
            bg = bg + 0B111
          end
        end
            while bb <= a9 do
            local bd = a8 [bb];
            bb = bb + 1;
              if bd == 0X2 then
              ba [# ba + 0b1] = bc (49, 0XF)
            elseif
              bd == 0b0 or bd == 1 then
              local be = bc (0X1C, 0b1111111);
                if be > a9 - bb + 1 or be > a_ then
                error ()
              end
                  local bf = {} for bh = 0x1, be do bf [bh] = aa (a8 [bb + bh - 0b1])
                end
                local bg = ab (bf);
                bb = bb + be;
                  if bd == 1 then
                  bg = tonumber (bg);
                    if bg == nil then
                    error ()
                  end
                end
                ba [# ba + 0X1] = bg
              else
                error ()
              end
            end
            return ba
          end
          local aa = getfenv ()
          local ab, an, ao, ap = aa.string.byte, aa.math.min, aa.bit32.band, aa.bit32.rshift
          local aa = ";gvGafJqQ4lcF>z_#kiBZ*|VXbUr71{yp9HEWR$T<)+Y?Cu&%Km!3L~A8xsMD5hj(O=2}ne0^to`N-6dSP@Iw"
              local aq = {} for a8 = 0B1, # aa do aq [ab (aa, a8)] = a8 - 1
            end
                local function aa (a8, a9) if type (a9) ~= "number" or a9 < 0x0 or a9 % 0B1 ~= 0 or a9 > 9007199254740991 or type (a8) ~= "table" then
                error (nil, 0x0)
              end
              local a_ = a9 == 0B0 and 0 or (a9 - 0x1) // 0B100 + 1
                local ba = (a_ + 0x197) // 408 if # a8 ~= ba then
                error (nil, 0x0)
              end
                    local bb = 0b0 for be in pairs (a8) do if type (be) ~= "number" or be % 1 ~= 0x0 or be < 0b1 or be > ba then
                    error (nil, 0)
                  end
                  bb = bb + 0X1
                end
                  if bb ~= ba then
                  error (nil, 0B0)
                end
                local bb = {};
                local bc = 0;
                    local bd = 0x0 for be = 0B1, ba do
                    local bf = a8 [be]
                      local be = an (0x7f8, (a_ - bd) * 5) if type (bf) ~= "string" or # bf ~= be then
                      error (nil, 0x0)
                    end
                        for bg = 0b1, # bf, 5 do
                            local bh = 0X0 for bi = 0B0, 4 do
                              local bj = aq [ab (bf, bg + bi)] if bj == nil then
                              error (nil, 0x0)
                            end
                            bh = bh * 0b1010101 + bj
                          end
                            if bh > 4294967295 then
                            error (nil, 0)
                          end
                              for bi = 0X18, 0B0, - 8 do
                                local bj = ao (ap (bh, bi), 0XFF) if bc < a9 then
                                bc = bc + 0b1;
                                bb [bc] = bj
                              elseif
                                bj ~= 0 then
                                error (nil, 0x0)
                              end
                            end
                            bd = bd + 0b1
                          end
                        end
                          if bc ~= a9 or bd ~= a_ then
                          error (nil, 0)
                        end
                        return bb
                      end
                        local ab do
                        local a8 = 0XB2
                        local a9 = aa ({"1+p}S1+4@(o>6$nsv$h{L$wIucO$swvglJWcnwVU0=8`AswG&kypJb%6C`6~Cp2CQ-F}%r*`NYihGy&J$6sTBgM2cy4CPY{~7kdyu?7tIT|3MM@*Y_n*~b)``Nd8OOOi}T;^ZpRDG85!dAxuH`C&D2g&oXF7h5K5V0<B|i)B3(Fc!v@YuVTBjsyL<is&g1M)WufPf`85@|1{4G~O=K-9b}C45n@0Q%tf{"}, a8)
                        local a_ = af (0B1 * ah (0), 0X0, 0b0)
                        local ba = 0;
                        local bb = 0X0;
                            local bc = 0B1 while bc <= a8 do
                            local bd = ae (85 + (bb % 0X100) * 0X22, 0B1110101, 149)
                            local be = ae (0x8, 0B11110, 15)
                            local bf = bd ["Cross"] (bd, be)
                            local bg = bf ["Dot"] (bf, ae (0X8, 0B111, 3))
                            local bf = a_ * bd
                              local bh = bd ["Dot"] (bd, be) + ((bg + ag (bf ["Dot"] (bf, be) + 0.5)) % 1048576) if type (bh) ~= "number" or bh ~= bh or bh % 0x1 ~= 0b0 or bh <= 0 then
                              error ()
                            end
                            bh = ai (bh, ((bb % 0X100000000) * 65599) % 0x100000000)
                                local bd = 0x40 while bd > 0B0 and bc <= a8 do bh = ai (bh, aj (bh, 13));
                                bh = ai (bh, ak (bh, 0x11));
                                bh = ai (bh, aj (bh, 0b101))
                                local bi = a9 [bc];
                                a9 [bc] = ai (bi, al (ai (bh, ba), 255));
                                ba = (ba * 0X1F + bi) % 16777216;
                                bc = bc + 0b1;
                                bd = bd - 1
                              end
                              bb = bb + 0X1
                            end
                            ab = am (a9, a8, 0b10010);
                              if # ab ~= 20 then
                              error ()
                            end
                          end
                          local an = u (ab [0x1], "new")
                            local function ao (...) return k (an (...))
                          end
                          local an = u (ab [0b10011], "fromOffset")
                            local ap = u (ab [20], "new") do
                            local a8 = 0X21B
                            local a9 = aa ({"Ya}=dU06?qzT(b3=-@9>bnZ#amihEl1(`60V3mQ4rG!4RrDfXssRd0H35Lv7*a;>eMfB%<-&01u)6;B|cV4-CfB2&y8&)MXr1-mCFk_nR#fjMA3P(E4pvM%u~G^iz)GLA|-u{mVLX>oM5dUh8Sg;~3XqO*rDy|~9BLrKz4WP!Mv6tm^^44G0LNFhaEsab0pR3#CY}f_77MUCVqzFsE?P|{<BMl_<igWsj}_DKghYyQ{v(YJuFat938lb)O$I$K4r)ODtq4^O$%jv5zrVe%AA~N-4)CwRCzQXlFQPiW-a&J^0T`*Lh|g=2FmA+Z9iahlZ3wg}~f_NLSU2eLH<9tHhFdHA681~2;G2XW==rUq2tH{Rk9y-J0*ldt9S&M~9t08IcghAWrPV7m=E;9>xb|bZ0eXsI;21H^?}7&Y<3{5?t6}E1(A&(Cv^MGRrf@je=kgJa34j)+MLBgatK|D<BdQCM(=g}}6->_vC<Bebd?;{^I^2xVKfffD)Th4>Wi{|j~&)&;tHPojUpry9T69SMGi``Dfy07E&J!}^ViWr6D=Vq(YS&)u_fozg41OdDC~>j~tN3o3ryx6ccdQ!zL0saHfbYJ@!p^jh?+S-C@}v=8-*!Fg<<RGj%qOE{c;s!_KC|?$Rh_wvvv^F_Dd#$Luh~LsUJcGjuOQ341a)&IO"}, a8)
                            local a_ = ao (ab [0X2]);
                            a_ [ab [0b101]] = false
                            local ba = ao (ab [3]);
                            ba [ab [0X6]] = an (256, 0X100);
                            ba [ab [0B111]] = a_
                            local a_ = ao (ab [4]);
                            a_ [ab [0X8]] = false;
                            a_ [ab [0b111]] = ba
                            local ba = an (0, 0x0)
                            local bb = 0b0;
                            local bc = 0;
                                local bd = 0X1 while bd <= a8 do
                                local be = 0B1000 * (bc % 256) a_ [ab [9]] (a_, {ap (ba, ba, an (0x60 + be, 0b1111000 + be)), ap (an (212, 0xbe), an (- 0B11011000, 0x128), ba)})
                                local be = a_ [ab [10]] (a_, 0.5)
                                local bf = ag ((be [ab [0XB]] [ab [0B1100]] * 256 + be [ab [11]] [ab [0XD]]) + 0.5)
                                local bg = ag ((be [ab [0b1110]] [ab [12]] * 0X100 + be [ab [0xe]] [ab [0B1101]]) + 0.5)
                                local be = ae (bf + 667, bg + 0X182, 721)
                                local bf = ae (20, 0X1, 0B11011)
                                local bg = be [ab [17]] (be, bf)
                                  local bh = be [ab [0x10]] (be, bf) + ((bg [ab [0B1011]] * 14 + bg [ab [0XE]] * 0B11 + bg [ab [15]] * 0xa) % 0x100000) if type (bh) ~= "number" or bh ~= bh or bh % 0b1 ~= 0 or bh <= 0x0 then
                                  error ()
                                end
                                bh = ai (bh, ((bc % 4294967296) * 0x1003f) % 4294967296)
                                    local be = 0B1000000 while be > 0 and bd <= a8 do bh = ai (bh, aj (bh, 0xd));
                                    bh = ai (bh, ak (bh, 0b10001));
                                    bh = ai (bh, aj (bh, 5))
                                    local bi = a9 [bd];
                                    a9 [bd] = ai (bi, al (ai (bh, bb), 0xff));
                                    bb = (bb * 0b11111 + bi) % 0x1000000;
                                    bd = bd + 1;
                                    be = be - 0X1
                                  end
                                  bc = bc + 0b1
                                end
                                ad = am (a9, a8, 18);
                                  if # ad ~= 0X66 then
                                  error ()
                                end
                              end
                                local function ab (a8) return ad [a8] - ad [0B1]
                              end
                              local aq = u (ad [2], ad [0X47])
                              local ar = {ad [0B11], ad [4], ad [0X5], ad [0b110], ad [7], ad [0x8], ad [0B1001], ad [10], ad [0xb], ad [0B1100], ad [13], ad [0XE], ad [0B1111], ad [16], ad [0X11], ad [0b10010], ad [19], ad [0x14], ad [0B10101], ad [22], ad [0X17]}
                              local as = u (ar, ab (0b11000))
                              local at = u (ar, ab (25))
                              local au = u (ar, ab (0x1a))
                              local av = u (ar, ab (0b11011))
                              local aw = u (ar, ab (28))
                              local ax = u (ar, ab (0X1D))
                              local ay = u (ar, ab (0B11110))
                              local az = u (ar, ab (31))
                              local aA = u (ar, ab (0x20))
                              local aB = u (ar, ab (0B100001))
                              local aC = u (ar, ab (34))
                              local aD = u (ar, ab (0x23))
                              local aE = u (ar, ab (0b100100))
                              local aF = u (ar, ab (37))
                              local aG = u (ar, ab (0X26))
                              local aH = u (ar, ab (0B100111))
                              local aI = u (ar, ab (40))
                              local aJ = u (ar, ab (0x29))
                              local aK = u (ar, ab (0b101010))
                              local aL = u (ar, ab (43))
                              local aM = u (ar, ab (0X2C))
                              local ab = u (ad [0B1001001], ad [76])
                              local ar = u (ad [0X49], ad [0b1001101])
                              local aN = u (ad [73], ad [0X4E])
                              local aO = u (ad [0b1001001], ad [79])
                              local aP = u (ad [0X49], ad [0b1010000])
                              local aQ = u (ad [73], ad [0x51])
                              local aR = u (ad [0b10], ad [82])
                              local aS = u (ad [0X2], ad [0B1010011])
                              local aT = u (ad [2], ad [0x54])
                              local aU = u (ad [0B10], ad [85])
                              local aV = u (ad [0x4a], ad [0B1010110])
                              local aW = u (ad [74], ad [0x57])
                              local aX = u (ad [0B1001010], ad [88])
                              local aY = u (ad [0x4a], ad [0b1011001])
                              local aZ = u (ad [74], ad [0x5a])
                              local a0 = u (ad [0b1001011], ad [91])
                              local a1 = u (ad [0X4B], ad [0B1011100])
                              local a2 = u (ad [75], ad [0x5d])
                              local a3 = u (ad [0B1001011], ad [94])
                              local a4 = u (ad [0x4b], ad [0b1011111])
                              local a5 = u (ad [75], ad [0X60])
                              local a6 = u (ad [0B1001011], ad [97])
                              local a7 = u (ad [0x4b], ad [0b1100010])
                                local u do
                                local a8 = ao (as);
                                a8 [av] = false
                                local a9 = ao (at);
                                a9 [aw] = an (ad [45], ad [0X2D]);
                                a9 [ax] = a8
                                local a8 = ao (au);
                                a8 [ay] = false;
                                a8 [ax] = a9
                                local a9 = an (0B0, 0) a8 [aD] (a8, {ap (a9, a9, an (ad [0X37], ad [0b111000])), ap (an (ad [53], ad [0x36]), an (ad [0b111001], ad [58]), a9)})
                                local a_ = a8 [aF] (a8);
                                  if type (a_) ~= "number" or a_ ~= a_ or a_ <= 0X0 then
                                  error ()
                                end
                                local a_ = a8 [aG] (a8, ad [0B101110]);
                                local ba = a_ [az];
                                  if type (ba) ~= "number" or ba ~= ba then
                                  error ()
                                end
                                local a_ = af (ah (0), 0X0, 0b0) [aM] [aA];
                                  if type (a_) ~= "number" or aq (a_) >= 0.001 then
                                  error ()
                                end
                                local a_ = ad [102]
                                local ba = aa ({"e%}^M&i%i|f}h@Pzr76HS4nl|h>f>QM&;Z2?T9%mCaL~3+Y?jHWko#5_&N!Mys{%V0X=dXD%dRSDNpVcSNSvv|ejrgXkR$gH+27KAVhuICjKafZTh`W}znL(c_rWNpz!qUJ(wZxp@r-t58WnO9r%r_<LIZ1-skEyY!y*VGSQ0``kpeYy8P9c3k<6y--rn3!j;z(&d9+-{8_Dl;0DB|3J)Su<1Y8836{fatS^Y>p9?u?54oCOQ4qAHM$bV`66%&K~XPUdaZsn(?jL#(i@#1^h{@(l_o&|h)3pOhg}FWq9@<qLx}|~3MHHG3aG7c#p_khLV{k?>2{^0&jG`-+awT?7fZ<EzV(;T3#EtZc=nT}7*tnD<UHliNzMN>mu%8n4%z>tJzV;sg8ulv2A<wM%brNdA%-!PVu2iw)j0aZV<5%G~KQE)p6z)dyzAC_(x2#mSzp(hL%LP$NhHdEWF$AJy(E0|f+g$O2sZ@!AM_3;Wlu{Z6|I1X99SI;DGHjhY_?PJP8|zNSWPvV#?dqGQHW#0g<Mu=E?lHsKDEy~i~`ZrA=0;YDMP^DKkCAIp54pfP;~}o|7`hQrY7`#7nL!lc~YD)^W3W)@|w0-DcqPj9XM!CBsIkc{T&wLy*pJl4!KCMBy<es+oWTa{c2!Tsoo95UG(CsZu~9njg_&~KT6+Z}G6yVI>TBUlgEm|huOls+cXbtm9#sL9`(i~vCfd8|cdey$&-o#9PL)Uh4X2F&&;kBNbL`=LWyIbIS3VB~7WpLGuV}hOOiN{sx7c;!y-i{zvVW)FVqAuapJ;I{oi=y!g1Ee2+RzAnHXmK`S%8Pg7R0+1fu#QBf=|;GLdzDH9E+F;+6CQ!Y!<+ojs*mW&*#?Vmx~b%TRMIU<dek|dx6ToT5Ye##(5ca~Ks98X;)>+_1I`zqi}b9#m81-`dpqeCS|l@Ht(_G$uo}RisFRN}Bcj1zdn(+BHiPnxN-=Ms^Hrkle${4l+OMFT1C_Q(62tunudY7RL1hCqkaN@8u1BkpAh$Qr<g-~zW$ZtR?09Q!F7>PsY^Adn5L`W0j4!ID?aC73H&ET4|6e)Mq=}pdN1?T#F1HeRjr(lZG7UHJmz5zJc7AR8-EdKt;@(Lo69p2VHscrq>MU{(9}*IFC?|z)|e=_#rQDf;tLr{Nz)XInVS*#~9bVPx4ZAao&ks<kX_A<f4cyzo`2+yW((eB4Bn__Rn(6a>^ZsLN1Bg#Edt&R0VGM`<m1~nh>{h|dJTJMJp9AB)*0&$v^EKdch6$VRg?fUrSB_0W>~>aVehxER~qHi4x|TgtFE2|OBzLSL-(^t&b_`<Hc(o6OU(piNDnt6W$g3~1SNJ>H5Il!!a!QD9nF^BqceuZ^E33S!zcor`D$y`4X-p{CMNd^Y>@p*$|qmZL?j3ek~dc+2!)&Fh&q}wnAd##Gg6uO<Z7Z>fB-f`389<FE4J2<2gsmOj7ClZksOkIfYGi4dFLB@79e;87Y_p!)T)Kc*Ckw!^+tV5_;q!|uAE_<EhxMP&{OV~F7AU8W%Ul~YWsc$%0K)~^B|~|l2#yq8|W7MYsK(lgp#4;;;TmY4{R=55Vf)jyubfsAzDC&*}*ICbDM5>d9W*n?nz7j0@@{|Y94VzbgXp2}~HVIlh;o-o!hIF=hvZM){H?8cJ;_ShACIWjPABG3U>_DFpsC<$DJx5pPdY9Jfs`i){mbbT8YCe(c@jW{=*s3VxZn@3GYCmczAug#UoP{xf>W6r&(-{czaph`(*Ij5!pcsVB&O{^dc79r=U757~vcaEi`nw={=eU"}, a_)
                                local bb = af (0X0, 0B1 * ah (0), 0X0)
                                local bc = 0B0;
                                local bd = 0;
                                    local be = 0x1 while be <= a_ do
                                    local bf = ad [0B1000001] * (bd % 256) a8 [aD] (a8, {ap (a9, a9, an (ad [55] + bf, ad [0X38] + bf)), ap (an (ad [0B110101], ad [54]), an (ad [0x39], ad [0b111010]), a9)})
                                    local bf = a8 [aE] (a8, ad [46])
                                    local bg = ag ((bf [az] [aB] * ad [0x2d] + bf [az] [aC]) + ad [0B101110])
                                    local bh = ag ((bf [aA] [aB] * ad [45] + bf [aA] [aC]) + ad [0x2e])
                                    local bf = ae (bg + ad [0b111011], bh + ad [60], ad [0X3D])
                                    local bi = ae (ad [0b111110], ad [63], ad [0X40])
                                    local bj = bf [aL] (bf, bi)
                                    local bk = bb * bf
                                    local bl = ag (bk [az] + ad [0b101110]);
                                    local bm = ag (bk [aA] + ad [46]);
                                    local bn = ag (bk [aK] + ad [0x2e])
                                    local bk = (bg % ad [0b1001000] + 1) + (bh % ad [0X48] + 0b1) + ((bg + bh) % ad [72] + 0X1)
                                      local bg = bf [aH] (bf, bi) + ((bj [az] * ad [0B1000011] + bj [aA] * ad [68] + bj [aK] * ad [0X45] + bl * ad [0b1000011] + bm * ad [68] + bn * ad [0x45] + bk) % ad [0b1000110]) if type (bg) ~= "number" or bg ~= bg or bg % 1 ~= 0X0 or bg <= 0B0 then
                                      error ()
                                    end
                                    bg = ai (bg, ((bd % 0X100000000) * 65599) % 0x100000000)
                                        local bf = ad [66] while bf > 0x0 and be <= a_ do bg = ai (bg, aj (bg, ad [0b101111]));
                                        bg = ai (bg, ak (bg, ad [48]));
                                        bg = ai (bg, aj (bg, ad [0x31]))
                                        local bo = ba [be];
                                        ba [be] = ai (bo, al (ai (bg, bc), ad [0B110010]));
                                        bc = (bc * 31 + bo) % 16777216;
                                        be = be + 0X1;
                                        bf = bf - 0B1
                                      end
                                      bd = bd + 1
                                    end
                                    u = am (ba, a_, 0X3C);
                                      if # u ~= 0b1000101 then
                                      error ()
                                    end
                                  end
                                  return {pXAT = ac, mdjd = ad, aq9Sk = u, mVF13 = aI, bcs0k = aJ, qPb = ab, cYJm = ar, _0A = aN, yfMP5b = aO, djmJ2K = aP, n8dvI = aQ, oBy = aR, d6I8 = aS, pNne = aT, ozV49x = aU, kLy = aV, deYdEE = aW, aiq = aX, duK = aY, dS7 = aZ, zkjBt = a0, wbPPYd = a1, tMkV = a2, zo75t = a3, jMDKb = a4, mGp = a5, fqjCt = a6, xYD = a7}
                                end
                                )
                                    local k = true for u = # y, 1, - 0x1 do
                                      local aa = pcall ( function () y [u]:Destroy ()
                                    end
                                      ) if not aa then
                                      k = false
                                    end
                                  end
                                    y = nil if not z or not k then
                                    error (nil, 0B0)
                                  end

--============================================================================
-- SECTION: VM_ALIAS_AND_ENVIRONMENT_CONTEXT
-- Original byte range: [10923, 11452); raw bytes: 529; SHA-256: d0a6627a5b966c298848dfec0dd29c07607b7e10ed4d213a4f061d4cf98ef187
-- Exact alias/environment setup needed to interpret the later guard and getfenv/setfenv-style probe.
local y, k, z, b, J, N, F, Y, q, g, a, H, I, B, d, w, K, S, G, A, v, p, e, L, j, W, n, C = U.pXAT, U.mdjd, U.aq9Sk, U.mVF13, U.bcs0k, U.qPb, U.cYJm, U._0A, U.yfMP5b, U.djmJ2K, U.n8dvI, U.oBy, U.d6I8, U.pNne, U.ozV49x, U.kLy, U.deYdEE, U.aiq, U.duK, U.dS7, U.zkjBt, U.wbPPYd, U.tMkV, U.zo75t, U.jMDKb, U.mGp, U.fqjCt, U.xYD
local U = getfenv ()
local o = getfenv;
local t = U [k [101]]
local l = n;
local n = C;
local C = v
local v = type;
local h = getmetatable;
local O = rawget;
local Z = next
local Q = U [k [0X63]] and U [k [0B1100011]].info
local k = {n = 0}
local f = setmetatable ({}, {__mode = (z [0x1])});
local i = {}
local D, R

--============================================================================
-- SECTION: VM_DIGEST_AND_STRUCTURAL_INTEGRITY
-- Original byte range: [87052, 97302); raw bytes: 10250; SHA-256: 932ef11f607afd087d05c888c9edcdd560a0db0583a10199398db488bda697a8
-- Includes byte reader failures, checksum H, chunk digest verification, L/W fingerprints,
-- frozen tables, guarded prototype registration, and the prototype decoder/validator.
  local function g () c.error ((z [0B11000]), 0)
end
  local function a (u)
  local aa = 0X1;
  local ab = # u;
      local ac = {} function ac.bytes (ad) if ad < 0B0 or aa + ad - 1 > ab then
      g ()
    end
    local ae = c.string_sub (u, aa, aa + ad - 0X1);
    aa = aa + ad;
    return ae
  end
      function ac.byte () if aa > ab then
      g ()
    end
    ;
    local ad = c.string_byte (u, aa);
    aa = aa + 0b1;
    return ad
  end
    function ac.u ()
        local ad, ae = 0, 0x1 for af = 0B1, 10 do
        local af = ac.byte ();
          ad = ad + (af % 0X80) * ae if af < 0b10000000 then
          return ad
        end
        ;
        ae = ae * 128
      end
      g ()
    end
      function ac.s ()
      local ad = ac.u ();
        if ad % 0x2 == 0b1 then
        return - (ad + 1) / 0X2
      end
      ;
      return ad / 0B10
    end
      function ac.u32 ()
      local ad, ae, af, ag = c.string_byte (ac.bytes (4), 0x1, 0B100);
      return ad + ae * 0X100 + af * 65536 + ag * 0x1000000
    end
        function ac.done () if aa ~= ab + 1 then
        g ()
      end
    end
    return ac
  end
    local function H (u)
        local aa, ab = 0x1, 0b0 for ac = 1, # u do aa = (aa + c.string_byte (u, ac)) % 65521;
        ab = (ab + aa) % 0xfff1
      end
      return ab * 65536 + aa
    end
      local d = a (S) if d.bytes (0X4) ~= (z [0B11001]) or d.byte () ~= 28 or d.byte () ~= 0xa then
      g ()
    end
    local w = d.byte ();
      if w > 0b1 then
      g ()
    end
      if d.byte () ~= 1 then
      g ()
    end
    local K = c.table_freeze ({0x5e7d, 16132, 0XC2B, 48822, 0x9960, 25121, 0XBCF5, 44250, 0XE9F4, 30583, 0x8a05, 26946, 0xa066, 6800, 0x4e82, 48635, 0x2c05, 17753, 0XFF00, 50121, 0XD796, 25055, 0xdcfe, 8993, 0xc657, 30938, 0x540f, 35212, 0X5285, 33193, 0xdec4, 63680, 0xc76a, 41773, 0XCF03, 30846, 0XF155, 10779});
    local G = c.table_freeze ({0x5052, 4370, 0xdc47, 15412, 0xac82, 56625, 0X275F, 10696, 0X37BF, 4170, 0x9ff0, 947, 0XC161, 6135, 0X6603, 27213, 0x222a, 45456})
        local function A (u) if u < 0X1 or u >= 0X7FFFFFFF then
        g ()
      end
      local aa = c.table_clone (K);
      local ab = c.table_clone (G)
            local function ac (ad) for ae = # ad, 0B10, - 1 do u = (u * 48271) % 0X7FFFFFFF;
            local af = (u % ae) + 0X1 ad [ae], ad [af] = ad [af], ad [ae]
          end
        end
        ac (aa);
        ac (ab) return c.table_freeze (aa), c.table_freeze (ab)
      end
      local p = d.u ();
        local e = d.u () if e ~= 0b101011 or p ~= 0 then
        g ()
      end
          local p = {} for u = 0X1, e do
          local aa = d.byte ();
            if aa > 0b1 then
            g ()
          end
            local ab = {} if aa == 1 then
            ab.key = d.bytes (0X20);
            ab.nonce = d.bytes (0b1100)
          end
          local aa = d.u ();
          ab.digest = d.u32 ();
          ab.raw = d.bytes (aa) p [u] = c.table_freeze (ab)
        end
        d.done ();
        d = nil;
        S = nil
        local d = {};
        local S = {};
        local e = {}
          local function L (u, aa, ab)
          local ac = 1
            local function ad (af) ac = (ac * 0x21 + af) % z [0b11]
          end
              local function ae (af) if not c.table_isfrozen (af) then
              g ()
            end
            ad (# af);
                for ag = 1, # af do ad (af [ag])
              end
            end
            ad (u.execution);
            ad (aa);
            ad (ab.scratchBound);
            ad (ab.recipeCount);
            ad (ab.count);
            ad (ab.instructionCount) ad (ab.nextToken);
              ad (ab.targetToken) ae (ab.selectors) ae (ab.starts) ae (ab.fields) ae (ab.operandKinds) ae (ab.operands) ae (ab.immediates) if ab.dependencies then
              ae (ab.dependencies);
                ae (ab.dependencyReads) if not c.table_isfrozen (ab.producerSites) or not c.table_isfrozen (ab.lockedInputs) then
                g ()
              end
              local af = 0X0;
                  for ag in c.pairs (ab.producerSites) do af += 0B1
                end
                  if af ~= # ab.dependencyReads then
                  g ()
                end
                af = 0;
                    for ag in c.pairs (ab.lockedInputs) do af += 0x1
                  end
                    if af ~= # ab.dependencyReads then
                    g ()
                  end
                      for ag = 0B1, # ab.dependencyReads do
                        local ah = (ag - 1) * 0x6 + 0B1 if ab.producerSites [ab.dependencyReads [ag]] ~= ah or ab.lockedInputs [ab.dependencies [ah + 2]] ~= ah then
                        g ()
                      end
                    end
                  else
                    ad (0x0)
                  end
                    if u.execution == 0B1 then
                      local af = N if # ab.handlers ~= ab.instructionCount or not c.table_isfrozen (ab.handlers) then
                      g ()
                    end
                          for ag = 1, ab.instructionCount do if ab.handlers [ag] ~= af [ab.selectors [ag]] then
                          g ()
                        end
                      end
                    end
                    return ac
                  end
                    local function W (u)
                    local aa = 0x1
                      local function ab (ac) aa = (aa * 0b100001 + ac) % z [3]
                    end
                    ab (u.execution);
                      ab (u.residency) ab (u.constantCount) if u.constantCount > 0x0 then
                      ab (H (u.constantData))
                    end
                        for ac, ad in c.ipairs (u.order) do ab (ad) ab (L (u, ad, u.blocks [ad]))
                      end
                      return aa
                    end
                      local function L (u, aa)
                      local ab = u.constantRead (aa);
                      local u = # ab
                      local aa = a (ab);
                      local ac = aa.byte ();
                        local ad if ac == 0b0 then
                        ad = nil
                      elseif
                        ac == 1 then
                        ad = false
                      elseif
                        ac == 0X2 then
                        ad = true
                      elseif
                        ac == 0B11 then
                        ad = c.tonumber (aa.bytes (aa.u ()));
                          if ad == nil then
                          g ()
                        end
                      elseif
                        ac == 4 then
                        ad = c.string_unpack ((z [0x1a]), aa.bytes (0B1000))
                      elseif
                        ac == 5 or ac == 0x6 then
                        ad = aa.bytes (aa.u ())
                      else
                        g ()
                      end
                      aa.done () return c.table_freeze ({value = ad, fingerprint = H (ab), bytes = u})
                    end
                    local m = {};
                    local E = c.table_freeze ({})
                    local P = {order = {}, head = 0b1, count = 0, bytes = 0X0}
                      local function r (u, aa, ab)
                      local ac = m [u];
                        local ad = ac [ab] if ad ~= nil then
                        return ad
                      end
                        ad = L (u, ab - 0B1) if ad.bytes <= 65536 then
                            local ae = P while ae.count >= 32 or ae.bytes + ad.bytes > 0x10000 do
                            local ag = ae.order [ae.head] c.rawset (ag.page, ag.slot, nil);
                            ag.entries [ag.slot] = nil;
                            ae.order [ae.head] = nil ae.head = ae.head % 0x20 + 0b1;
                            ae.count -= 1;
                            ae.bytes -= ag.entry.bytes
                          end
                          local af = (ae.head + ae.count - 0X1) % 0B100000 + 1 ae.order [af] = {page = aa, entries = ac, slot = ab, entry = ad} c.rawset (aa, ab, ad.value);
                          ac [ab] = ad ae.count += 0X1;
                          ae.bytes += ad.bytes
                        end
                        return ad
                      end
                          local function L (u) if u.constantCount == 0b0 then
                          return E
                        end
                        m [u] = {}
                          local aa = c.setmetatable ({}, {__index = function (ab, ac) return r (u, ab, ac).value
                        end
                        }) return aa
                      end
                          local function m (u) if u.guard or false or (u.precheck and not e [u]) then
                            if not c.table_isfrozen (u) or W (u) ~= S [u] then
                            g ()
                          end
                            if u.precheck then
                            e [u] = true
                          end
                        end
                      end
                        local function e (u, aa, ab)
                        local aa = a (ab)
                          local ab, ac, ad = u.valueTags, u.actionTags, u.layout if u.scope == 3 then
                          ab, ac = A (aa.u32 ());
                          ad = aa.byte ();
                            if ad > 0x1 then
                            g ()
                          end
                        end
                        local ae = aa.u ();
                          if ae > 0b10 then
                          g ()
                        end
                          local af, ag, ah, ai, aj if ae > 0 then
                          af = {};
                          ag = {};
                          ah = {};
                          ai = {};
                              aj = {} for ax = 0X1, ae * 0B110 do
                              local ay = aa.u ();
                                if ay > 4294967295 then
                                g ()
                              end
                              ;
                              af [ax] = ay
                            end
                          end
                          local ae, ak = {}, {}
                          local al = {}
                          local am, an, ao = {}, {}, {}
                          local ap, aq = 0, 0X0
                                  local function ar (ax, ay, az) for aA = 0b1, ax do if az then
                                  ap += 1;
                                  am [ap] = 0X1;
                                  an [ap] = aa.u ()
                                else
                                  aq += 0B1;
                                  ao [aq] = ay and aa.s () or aa.u ()
                                end
                              end
                            end
                              local function as (ax, ay, az, aA, aB)
                              local aC, aD, aE = 0, 0X0, 0B0 aC = aa.u ();
                                if aC > az then
                                g ()
                              end
                              aD = ax [4];
                                if aD == - 0x1 then
                                aD = aa.byte ()
                              end
                              ;
                                if aD < 0B0 or aD > 2 then
                                g ()
                              end
                                if aD ~= 0X0 then
                                aE = aa.u ();
                                  if aC ~= 0B0 or (aD == 1 and aE >= u.max) or (aD == 0x2 and aE >= # u.captures) then
                                  g ()
                                end
                              end
                                    local function aF () for aG = 0b1, ax [1] do
                                    local aH;
                                      if ax [0x3] then
                                      aH = ax [0B11] [aG]
                                    else
                                      aH = aa.byte ()
                                    end
                                    ;
                                      local aI = 0 if aH < 0x1 or aH > 0b111 then
                                      g ()
                                    end
                                      if aH == 5 or aH == 0X6 then
                                      aI = aa.s ()
                                    elseif
                                      aH ~= 0b111 then
                                      aI = aa.u ()
                                    end
                                      if (aH == 1 and (aI < 0X1 or aI > az or not ay [aI])) or (aH == 0b10 and aI >= u.max) or (aH == 3 and aI >= # u.captures) or (aH == 0x4 and aI >= u.constantCount) then
                                      g ()
                                    end
                                    ap += 0b1;
                                    am [ap] = aH;
                                      an [ap] = aI if af then
                                        aj [ap] = aB if aH == 4 then
                                        local aJ = (aA - 0X1) * 0b100 + aG;
                                        ag [aJ] = aI;
                                        ah [aJ] = ap
                                      end
                                    end
                                  end
                                end
                                al [aA] = ap + 1;
                                  al [aA + 0X1] = aq + 0B1 if ad == 0 then
                                  aF ();
                                  ar (ax [0X2], true, false)
                                else
                                  ar (ax [0b10], true, false);
                                  aF ()
                                end
                                  if ax [5] then
                                  local aG = ao [al [aA + 0x1]];
                                    if aG < 0b0 or aG >= u.constantCount then
                                    g ()
                                  end
                                    if af then
                                    local aH = (aA - 1) * 0X4;
                                    ag [aH] = aG;
                                    ah [aH] = - al [aA + 0B1]
                                  end
                                end
                                  if aC ~= 0 then
                                  ay [aC] = true
                                end
                                al [aA + 0x2] = aC;
                                al [aA + 0b11] = aD;
                                al [aA + 4] = aE
                              end
                              local at = aa.u ();
                              local au = aa.u ();
                              local av = 0x0
                                  local aw = {} for ax = 0B1, au do
                                  local ay = ab [aa.byte ()];
                                  local az = Y [ay];
                                    if az == nil then
                                    g ()
                                  end
                                  ae [ax] = ay;
                                        ak [ax] = av * 5 + 0X1 for aA, aB in c.ipairs (az) do av += 0B1 if af then
                                        ai [av] = ax
                                      end
                                      as (aB, aw, at, (av - 1) * 0X5 + 0b1, ax)
                                    end
                                  end
                                    if at > av then
                                    g ()
                                  end
                                  local ab = ac [aa.byte ()];
                                  local ac = q [ab];
                                    if ac == nil then
                                    g ()
                                  end
                                  local as = av * 5 + 0x1 ae [au + 0B1] = ab;
                                  ak [au + 1] = as al [as] = ap + 0X1;
                                  al [as + 0B1] = aq + 1 al [as + 0x2] = 0B0;
                                  al [as + 3] = 0X0;
                                    al [as + 0B100] = 0 if ad == 0x0 then
                                    ar (ac [0b1], false, true);
                                    ar (ac [2], true, false)
                                  else
                                    ar (ac [0x2], true, false);
                                    ar (ac [0B1], false, true)
                                  end
                                      for ax = al [as], ap do
                                      local ay = an [ax];
                                        if ay < 1 or ay > at or not aw [ay] then
                                        g ()
                                      end
                                    end
                                    local ab, ac = aa.u (), aa.u ()
                                      local ad = u.encodedBlocks if ab ~= 0x0 and ad [ab] == nil then
                                      g ()
                                    end
                                      if ac ~= 0b0 and ad [ac] == nil then
                                      g ()
                                    end
                                      local ad = {selectors = c.table_freeze (ae), starts = c.table_freeze (ak), fields = c.table_freeze (al), operandKinds = c.table_freeze (am), operands = c.table_freeze (an), immediates = c.table_freeze (ao), nextToken = ab, targetToken = ac, count = au, instructionCount = au + 1, recipeCount = av, scratchBound = at} if af then
                                          local ax, ay, az = {}, {}, {} for aA = 0x1, # af, 0b110 do
                                          local aB, aC, aD, aE = af [aA], af [aA + 1], af [aA + 0X2], af [aA + 0b11]
                                          local aF = ah [aB];
                                            local aG = ai [c.math_floor (aB / 20) + 0X1] if aB % 0B10100 > 3 or aF == nil or ag [aB] ~= aC or ax [aF] ~= nil or ay [aD] ~= nil then
                                            g ()
                                          end
                                            if (aE ~= 0X2 and aE ~= 0B11) or am [aD] ~= aE or an [aD] ~= 0 then
                                            g ()
                                          end
                                            if aG == nil or aj [aD] == nil or aG >= aj [aD] then
                                            g ()
                                          end
                                          az [# az + 0X1] = aF;
                                          ax [aF] = aA;
                                          ay [aD] = aA
                                        end
                                        ad.dependencies = c.table_freeze (af);
                                        ad.dependencyReads = c.table_freeze (az) ad.producerSites = c.table_freeze (ax);
                                        ad.lockedInputs = c.table_freeze (ay)
                                      end
                                        if u.execution == 0b1 then
                                        local ax = N
                                            local ay = c.table_create (au + 1) for az = 0x1, au + 0B1 do
                                              local aA = ax [ae [az]] if aA == nil then
                                              g ()
                                            end
                                            ay [az] = aA
                                          end
                                          ad.handlers = c.table_freeze (ay)
                                        end
                                        ad = c.table_freeze (ad) aa.done () return ad
                                      end
                                        local function Y (u)
                                        local aa = d [u];
                                          if aa ~= nil then
                                          return aa
                                        end
                                        local aa = p [u];
                                          if aa == nil then
                                          g ()
                                        end
                                          local ab = aa.raw if aa.key then
                                          c.error ((z [27]), 0x0)
                                        end
                                          if H (ab) ~= aa.digest then
                                          g ()
                                        end
                                        local aa = a (ab);
                                        local ab = aa.byte ();
                                          if ab > 0B11 then
                                          g ()
                                        end
                                          local ac, ad, ae = K, G, w if ab == 1 or ab == 0X2 then
                                            ac, ad = A (aa.u32 ()) if ab == 0B10 then
                                            ae = aa.byte ();
                                              if ae > 1 then
                                              g ()
                                            end
                                          end
                                        end
                                        local af = aa.byte ();
                                          if af > 0X1 then
                                          g ()
                                        end
                                          if af == 0b1 then
                                          aa.s ()
                                        end
                                        local af = {params = aa.u (), max = aa.u (), entry = aa.u ()}
                                        local ag = aa.u ();
                                        af.vararg = c.bit32_band (ag, 1) ~= 0x0;
                                        af.precheck = c.bit32_band (ag, 0B10) ~= 0;
                                        af.guard = c.bit32_band (ag, 0X4) ~= 0b0;
                                        af.native = c.bit32_band (ag, 32) ~= 0x0 af.performance = aa.u ();
                                        af.execution = aa.byte ();
                                          if af.execution > 0b1 then
                                          g ()
                                        end
                                        af.residency = aa.byte ();
                                          if af.residency > 0 then
                                          g ()
                                        end
                                        local ag = aa.u ();
                                          if ag > 0X0 then
                                          aa.bytes (ag - 0B1)
                                        end
                                        local ag = aa.u ();
                                          af.constantCount = ag if ag > 0 then
                                          af.constantData = aa.bytes (aa.u ())
                                            local aj, ak = F (af.constantData, u - 0x1, false) if ak ~= ag then
                                            g ()
                                          end
                                          af.constantRead = aj
                                        else
                                          af.constantData = (z [0B10100])
                                        end
                                        local ah = {};
                                            ag = aa.u () for aj = 1, ag do aa.s ();
                                            local ak = aa.byte ();
                                            local al = aa.u ();
                                              if ak > 0x1 then
                                              g ()
                                            end
                                            ;
                                            ah [aj] = c.table_freeze ({ak, al})
                                          end
                                          af.captures = c.table_freeze (ah)
                                          local ah = {};
                                          ag = aa.u ();
                                              for aj = 0b1, ag do ah [aj] = aa.u ();
                                                if ah [aj] >= af.max then
                                                g ()
                                              end
                                            end
                                            af.cells = c.table_freeze (ah)
                                            local ah, ai = {}, {};
                                                ag = aa.u () for aj = 1, ag do
                                                local ak = aa.u ();
                                                  if ak == 0X0 or ah [ak] ~= nil then
                                                  g ()
                                                end
                                                local al = aa.u ();
                                                ah [ak] = aa.bytes (al);
                                                ai [aj] = ak
                                              end
                                                if ah [af.entry] == nil then
                                                g ()
                                              end
                                              af.encodedBlocks = c.table_freeze (ah);
                                              af.order = c.table_freeze (ai) af.valueTags = ac;
                                              af.actionTags = ad af.layout = ae;
                                              af.scope = ab
                                                  local ab = {} for aj, ak in c.ipairs (ai) do ab [ak] = e (af, ak, ah [ak])
                                                end
                                                af.blocks = c.table_freeze (ab);
                                                af.encodedBlocks = nil af.valueTags = nil;
                                                af.actionTags = nil;
                                                af.layout = nil;
                                                af.scope = nil af.constantValues = L (af) aa.done ();
                                                  af = c.table_freeze (af) if af.guard or af.precheck or false then
                                                  S [af] = W (af)
                                                end
                                                d [u] = af;
                                                p [u] = nil return af
                                              end

--============================================================================
-- SECTION: RUNTIME_ENVIRONMENT_AND_GUARD_ENFORCEMENT
-- Original byte range: [99832, 101225); raw bytes: 1393; SHA-256: 80e10c9bcaee85e1fa372573bfad528c966c895397fc83b67be07654dc9e6a15
-- Includes environment-identity probing, closure wrapping with m(proto), and frame-entry m(proto).
  local function H (u)
    local aa = J [u] if aa ~= nil then
    return aa
  end
  t (y, u)
    local ab, ac = y (), y () t (y, U) aa = ab == ac if a == 0x20 then
    J = setmetatable ({}, {__mode = (z [0B1])});
    a = 0
  end
  J [u] = aa;
  a = a + 0X1 return aa
end
    local function y (u, aa, ab) if v (u) == (z [0B1011]) and v (aa) == (z [11]) and v (ab) == (z [0xb]) then
    return u, aa, ab
  end
      for ad = u, aa, ab do break
    end
        local function ac (ad) if v (ad) == (z [0b1011]) then
        return ad
      end
          for ae = ad, ad, 0 do return ae
        end
        return 0x0 / 0B0
      end
      return ac (u), ac (aa), ac (ab)
    end
      R = function (u, aa, ab)
      local ac = Y (u)
        local ad = F [u] if ad then
          local ae, af if ac.guard or ac.precheck then
            ae = function () m (ac)
          end
            af = function (...) ae ();
            return ...
          end
        else
        end
          local ag = ad (aa, ab or U, ae, af) if ab ~= nil and ab ~= U then
          t (ag, ab)
        end
        return ag
      end
        if ac.native then
        error ((z [59]), 0x0)
      end
      local ac = {a = u, b = aa};
        local u u = function (...)
        local ae = D (ac, l (...), u) return n (ae, 0b1, ae.n)
      end
        f [u] = ac if ab ~= nil and ab ~= U then
        t (u, ab)
      end
      return u
    end
      local function y (u, aa, ab, ac, ad, ae)
      local af = Y (u.a);
      m (af)
          local ag = {proto = af, closure = u, registers = {}, cellregs = {}, scratch = {}, top = af.params, token = af.entry, node = 1, continuation = ab, base = ac, count = ad, fn = ae} for ah = 0X1, # af.cells do
          local ai = af.cells [ah];
          ag.cellregs [ai] = true;
          ag.registers [ai] = {}
        end
            for ah = 0b1, af.params do x (ag, ah - 1, aa [ah])
          end
            local u = k if af.vararg then
              local ah = B (aa.n - af.params, 0X0) if ah > 0b0 then
              u = {n = ah};
                  for ai = 1, ah do u [ai] = aa [af.params + ai]
                end
              end
            end
            ag.varargs = u return ag
          end

--============================================================================
-- SECTION: ENVIRONMENT_PROBE_DISPATCH_CALLSITE_CONTEXT
-- Original byte range: [109410, 110150); raw bytes: 740; SHA-256: 5ea55a27a02bde02d083a51fe29a69f63bc98c752e5f3051df12854e2468041e
-- Exact context around the dispatcher branch that invokes H(environment).
-- This excerpt is contextual and is not intended to compile by itself.
stCursor = nil
else
  g ()
end
end
else
    if an < 0x17f7 then
      if an == 4370 then
      local ap = ao;
      local aq = af.fields;
      local ar = af.immediates;
      local as = aq [ap + 0x1];
      ad.token = af.nextToken;
      ad.node = 0b1
      local ap = ar [as + 1] + 0X1;
      local aq = o (ad.fn);
      local at = i [ap]
      local au;
        if at ~= nil then
        au = aq == o (at)
      else
        au = H (aq)
      end
        if at == nil or not au then
        local av = Y (ap);
          if # av.captures ~= 0B0 then
          error ((z [66]), 0x0)
        end
        at = R (ap, {}, aq);
          if au then
          i [ap] = at
        end
      end
      x (ad, ar [as], at)
    else
      g ()
    end
  else
      if an == 0X17F7 then
      local ap = ao;
      local aq = af.fields;
      local ar = af.immediates;
      local as = aq [ap + 0b1];
      ad.token = af.nextToken;
      ad.node = 1
      local ap = V (ad, ar [as]);
      local aq = V (ad, ar [as + 0x1]);
      local at = V (ad, ar [as + 0B10])
        local au, av = b (ac, ap, {n = 2, [0X1] = aq, [0B10] = at}, 2, ar [as + 0X3], ar [as + 0b100]) if not au and ar [as + 4]

