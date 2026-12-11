import 'package:app_game_characters/app_game_characters.dart' as characters;
import 'package:app_story_feihu_waizhuan/app_story_feihu_waizhuan.dart'
    as feihu_waizhuan;
import 'package:app_story_xueshan_feihu/app_story_xueshan_feihu.dart'
    as xueshan_feihu;
import 'package:app_story_liancheng_jue/app_story_liancheng_jue.dart'
    as liancheng_jue;
import 'package:app_story_tianlong_babu/app_story_tianlong_babu.dart'
    as tianlong_babu;
import 'package:app_story_shediao_yingxiong_zhuan/app_story_shediao_yingxiong_zhuan.dart'
    as shediao_yingxiong_zhuan;
import 'package:app_story_baima_xiao_xifeng/app_story_baima_xiao_xifeng.dart'
    as baima_xiao_xifeng;
import 'package:app_story_luding_ji/app_story_luding_ji.dart' as luding_ji;
import 'package:app_story_xiaoao_jianghu/app_story_xiaoao_jianghu.dart'
    as xiaoao_jianghu;
import 'package:app_story_shujian_enchou_lu/app_story_shujian_enchou_lu.dart'
    as shujian_enchou_lu;
import 'package:app_story_shendiao_xialv/app_story_shendiao_xialv.dart'
    as shendiao_xialv;
import 'package:app_story_xiake_xing/app_story_xiake_xing.dart' as xiake_xing;
import 'package:app_story_yitian_tulong_ji/app_story_yitian_tulong_ji.dart'
    as yitian_tulong_ji;
import 'package:app_story_bixue_jian/app_story_bixue_jian.dart' as bixue_jian;
import 'package:app_story_yuanyang_dao/app_story_yuanyang_dao.dart'
    as yuanyang_dao;

/// Authoring inputs; these packages are not enabled runtime content.
typedef ContentPackageSource = ({
  String packageName,
  String id,
  String manifestUri,
});

const ContentPackageSource characterPackageSource = characters.characterPackage;

const List<ContentPackageSource> storyPackageSources = [
  feihu_waizhuan.storyPackage,
  xueshan_feihu.storyPackage,
  liancheng_jue.storyPackage,
  tianlong_babu.storyPackage,
  shediao_yingxiong_zhuan.storyPackage,
  baima_xiao_xifeng.storyPackage,
  luding_ji.storyPackage,
  xiaoao_jianghu.storyPackage,
  shujian_enchou_lu.storyPackage,
  shendiao_xialv.storyPackage,
  xiake_xing.storyPackage,
  yitian_tulong_ji.storyPackage,
  bixue_jian.storyPackage,
  yuanyang_dao.storyPackage,
];
