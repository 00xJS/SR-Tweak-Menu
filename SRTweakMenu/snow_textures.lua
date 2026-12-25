-- SR Tweak Menu - the textures Christmas snow covers (snow.lua).
--
-- Measured from the city's geometry: for each texture, how much of the area it's on faces up.
-- FULL: at least 70% does (roads, sidewalks, grass, dirt, flat roofs). PART: ground textures that
-- are also on walls, kerbs and freeway sides, which get a lighter dusting. DECAL: road paint, cracks and
-- grime laid over the ground, which show faintly.
return {
  FULL = [[
    cc_blacktop_01_co cc_blacktop_02_co f19_rooftiles_co
    a01_ornament04_co a02_baseb_co a02_canvas_ca a03_concrete01_co a04_rooftiling_co a09_base_co
    a11_concrete_ce a11_rampcon a12_conc_trim1_co a12_dach_co a12_deco3_co a12_gates_me a12_roof_co a13_roof_wo
    a14_roof_wo a14_trim01_co a15_roof_co a17_stonesand_co a22_roof_wo b04_roof_co b07_concrete_co
    b08_blushingle b08_stntrim02 b09_shingles_co b10_wood02_wo b14_roof_co b16_groundtest_co b17_roof_co
    b22_roofshelter_tm b23_metalgate_me b25_arcdown2_wo b25_arcroof_me b25_roof2_co b26_roof_wo
    b28_roofmetal2_me b28_roofwin_pl b28_stopmetal_me b30_concrete_co b31_conc02_co b33_concrete_de_co
    b35_roof_me b36_concrete_st_co b41_pillarbase_co b41_plate_pl b43_conpattern_co b46_rof1_me
    b48_codowndrk_co b48_rooftar_co blstreetbase02_crack c01_hull_trim02_co c02_balcony01_co c02_conpa_co
    c02_grfl_co c02_me_me c02_roofunder01_tm c02_stairs01_co c04_foor_co c04_metal_me c07_asphalt_co c09_roof01
    c09_roof02 c13_shingles_co c15_wall_co c18_roof_co c19_sidestep_co c20_shingles_co c20_stairs2_co
    c23_costoned_co c25_concret_co c25_trim2_co c25_wall3_co c26_metal01_me c29_metal_co c31_balcground_co
    c32_conc_co c33_balconyflo_co c33_concrete01_co c33_stone_co c35_roof_wo c37_enflo_co c39_conc3_co
    c43_grfl_co c45_frame_tm c46_con01_co c47_flies_co c48_box01_me cc_brickbroken2_co cc_brickbroken_co
    cc_ctowntrim01d_co cc_e3_lane_01_co ccbrickxwalk01d_co ccconcretea_co ccdirta_gv ccpatfurna_me
    ccsidewalka_co ccsidewalkg_co ccsidewalki_co ccstreetabased_co ccwalkbrick02d_co ccwalkbrickd_co cemflr_ce
    cemflr_chip_ce cemflr_wtstain_ce chgrunso_dark chstoned3_co cobblestone_co concreteb01_co concreteb01_sp
    cs22r_roofrif_wd d05_florr01_co d10_concrete01_co d11_flies_co d11_roof_co d12_stairs_co d13_blushingle
    d15_roof_me d16_concrete_co d16_roof_me d16_stones_co d18_ground_co d20_metal_me d22_shopwiinside
    d23_concret_co d24_trims_co d25_trim01_co d28_cotrima_co d29_concrete1_co d31_gravel_co d33_roof_me
    d34_gravel_co d34_roof_wo d35_roof_wo d36_hole_me d36_roof_wo d37_cobase_co d38_rooftop_me d45_concrete2_co
    d45_roofshing_co d48_roof_me d50_roof_me dirtlot01_gv dry_leaves2 ds_mwalk_me e01_roof01_me e01_roof04_me
    e06_ground_gv e08_carb_ca e08_gold_me e09_shingles_co e10_ground_co e10_rooftop_co e11_conc01_co
    e22_roof_me e29_roof_co e30_blushingle e31_roof_co e33_roof_co e34_shingles e45_awn01_ca e45_blueshingle_ce
    e51_lifeboattop_pl e52_bay01_pl f01_betonblnk_co f07_bground_co f07_bgrounds_co f07_conc2_co f09_roof
    f11_mepa_me f16_con_co f17_roof f19_conc1_co f22_conc02_co f26_walltop_co f29_wood_wo f31_roof_wo
    f32_roof_co f36_roof fmprklined_co g09_circletank_me g09_concrete01_co g13_gravel_co g14_stone1_co
    g21_wood_wo geddgrass01_gs geddgrass02_gs gegrass01_gs gegrass01mp_gs gegrass02_gs gegrasstall01_gs
    gun_woodtop_wo h03_roof_co h04_fo-rest_me h06_neutralcol_co hardwoodoak01_wo i03_gendirt_co
    i05_concrete_diff_co i08_graveledge1_co i08_rooft2_co i09_wood03 i09_wood03_wo i28_baseflr_co jt_semi1_3d
    kt_mulchring kt_mulchringalpha mb_sidewalk05 mbsand overhang01_me peagravel_gv plot_arrow roofmet_me
    rooftop_ce rubble_a01_alpha_gv sq_redwalk_detail sto_flrtrim_co ter_asphalt01_co ter_asphalt02_co
    ter_asphalt03_co ter_asphalt04_co ter_asphalt04_sp ter_coal01_gv ter_cobblestn_co ter_cobblestntrm_co
    ter_concrete05b_co ter_dirt01_dt ter_dirt02_dt ter_dirt03_dt ter_dirt04_dt ter_dirta01_gv ter_flagstn01
    ter_gravela01_gv ter_gravela01_sp ter_gravelrd2_gv ter_gravelrd_gv ter_lfsgrass02_gs ter_lfsgrass2_gs
    ter_lfsgrass_gs ter_newsidewk01_co ter_newsidewk02_co ter_newsidewk03_co ter_newsidewk04_co
    ter_pierconcrete_co ter_sand01_sa ter_sand02_sa ter_shoredirt ter_sidewlk01_co ter_sidewlk03_co
    ter_sidewlk04_co ter_sidewlk05_co ter_slab_wtstain_ce ter_street01_co ter_street02_co ter_street03_co
    ter_streetbase01_co ter_streetbase02_co ter_tiretrack_gv ter_woodchips01_gs ter_xwalk01_co treegrate_me
    tug_boat_id3 tug_boat_id5 tw_asphalt_base01 tw_dirta_gv tw_freewayln_01_co tw_freewayln_02_co tw_gravelb_gv
  ]],
  PART = [[
    a01_concrete01_co a02_base_co a18_concreat_co b36_concrete_co bonsaileaf1_gs c47_concrete1_co
    ccconcbased_co concretea01_co d04_conc01_co ge_gravel_gv grassplane03 mbshoregravel ter_concrete01_co
    ter_concrete03_co ter_concrete05_co ter_curbpaint01_co ter_curbpaint03_co tw_freeway_co
  ]],
  DECAL = [[
    a04_metall_decal b34_rust01 b35_roof_dirt_me b36_graffiti02_co b43_vdsh_ bballcourtlines c04_shdoor_dec
    c07_d_dreieck c08_decal_d c14_roof_decl c26_trim06_co cccrack02d_co cclzoned_co ccstreetedged_co
    ccstreetgrime01_co chgrunr cracksidewlk_decal d11_flies2_co d41_cigbutts_d e03_footprint e10_grndshdw_co
    e50_d_arrow e50_skidmark e50_skidmarkb e52_rustdec01 f19_mainwdec fmtiretr01 fmtiretr02 ge_graveldecal_gv
    ge_lfblend gegrss2sidewlk_gs h01_shdmpff_co lip_d_01 mansion_grass plot_ent_exit plot_lines plot_reserve
    railroad01_gv roadpatch2 runwayskid sq_redwalk_trim ter_2yellowstrp_co ter_btoppatch01_co
    ter_btoppatch02_co ter_btoppatch03_co ter_conln02_co ter_stgrime_co ter_streetbase03_co ter_streetbase04_co
    ter_whitedsh_co ter_whitestrp02_co ter_whitestrp_co ter_xwalk01_sp ter_xwalk02_co ter_yllwdsh_co
    tw_freewaycracks tw_freewaylngrime
  ]],
}
