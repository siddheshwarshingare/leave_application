// To parse this JSON data, do
//
//     final employeeDetailsModel = employeeDetailsModelFromJson(jsonString);

import 'dart:convert';

EmployeeDetailsModel employeeDetailsModelFromJson(String str) =>
    EmployeeDetailsModel.fromJson(json.decode(str));

String employeeDetailsModelToJson(EmployeeDetailsModel data) =>
    json.encode(data.toJson());

class EmployeeDetailsModel {
  final String? id;
  final String? empCode;
  final String? firstName;
  final dynamic lastName;
  final dynamic nickname;
  final dynamic devicePassword;
  final dynamic cardNo;
  final Department? department;
  final Position? position;
  final List<Area>? area;
  final dynamic hireDate;
  final dynamic gender;
  final dynamic birthday;
  final int? verifyMode;
  final dynamic empType;
  final dynamic validityStart;
  final dynamic validityEnd;
  final dynamic contactTel;
  final dynamic officeTel;
  final dynamic mobile;
  final dynamic national;
  final dynamic city;
  final dynamic address;
  final dynamic postcode;
  final dynamic email;
  final String? enrollSn;
  final dynamic aadhaarNo;
  final dynamic religion;
  final bool? enableAtt;
  final bool? enableOvertime;
  final bool? enableHoliday;
  final int? devPrivilege;
  final String? selfPassword;
  final List<dynamic>? flowRole;
  final int? status;
  final int? appStatus;
  final int? appRole;
  final String? updateTime;
  final String? fingerprint;
  final String? face;
  final String? vlFace;
  final String? palm;

  EmployeeDetailsModel({
    this.id,
    this.empCode,
    this.firstName,
    this.lastName,
    this.nickname,
    this.devicePassword,
    this.cardNo,
    this.department,
    this.position,
    this.area,
    this.hireDate,
    this.gender,
    this.birthday,
    this.verifyMode,
    this.empType,
    this.validityStart,
    this.validityEnd,
    this.contactTel,
    this.officeTel,
    this.mobile,
    this.national,
    this.city,
    this.address,
    this.postcode,
    this.email,
    this.enrollSn,
    this.aadhaarNo,
    this.religion,
    this.enableAtt,
    this.enableOvertime,
    this.enableHoliday,
    this.devPrivilege,
    this.selfPassword,
    this.flowRole,
    this.status,
    this.appStatus,
    this.appRole,
    this.updateTime,
    this.fingerprint,
    this.face,
    this.vlFace,
    this.palm,
  });

  factory EmployeeDetailsModel.fromJson(Map<String, dynamic> json) =>
      EmployeeDetailsModel(
        id: json["id"],
        empCode: json["emp_code"],
        firstName: json["first_name"],
        lastName: json["last_name"],
        nickname: json["nickname"],
        devicePassword: json["device_password"],
        cardNo: json["card_no"],
        department: json["department"] == null
            ? null
            : Department.fromJson(json["department"]),
        position: json["position"] == null
            ? null
            : Position.fromJson(json["position"]),
        area: json["area"] == null
            ? []
            : List<Area>.from(json["area"]!.map((x) => Area.fromJson(x))),
        hireDate: json["hire_date"],
        gender: json["gender"],
        birthday: json["birthday"],
        verifyMode: json["verify_mode"],
        empType: json["emp_type"],
        validityStart: json["validity_start"],
        validityEnd: json["validity_end"],
        contactTel: json["contact_tel"],
        officeTel: json["office_tel"],
        mobile: json["mobile"],
        national: json["national"],
        city: json["city"],
        address: json["address"],
        postcode: json["postcode"],
        email: json["email"],
        enrollSn: json["enroll_sn"],
        aadhaarNo: json["aadhaar_no"],
        religion: json["religion"],
        enableAtt: json["enable_att"],
        enableOvertime: json["enable_overtime"],
        enableHoliday: json["enable_holiday"],
        devPrivilege: json["dev_privilege"],
        selfPassword: json["self_password"],
        flowRole: json["flow_role"] == null
            ? []
            : List<dynamic>.from(json["flow_role"]!.map((x) => x)),
        status: json["status"],
        appStatus: json["app_status"],
        appRole: json["app_role"],
        updateTime: json["update_time"],
        fingerprint: json["fingerprint"],
        face: json["face"],
        vlFace: json["vl_face"],
        palm: json["palm"],
      );

  Map<String, dynamic> toJson() => {
    "id": id,
    "emp_code": empCode,
    "first_name": firstName,
    "last_name": lastName,
    "nickname": nickname,
    "device_password": devicePassword,
    "card_no": cardNo,
    "department": department?.toJson(),
    "position": position?.toJson(),
    "area": area == null
        ? []
        : List<dynamic>.from(area!.map((x) => x.toJson())),
    "hire_date": hireDate,
    "gender": gender,
    "birthday": birthday,
    "verify_mode": verifyMode,
    "emp_type": empType,
    "validity_start": validityStart,
    "validity_end": validityEnd,
    "contact_tel": contactTel,
    "office_tel": officeTel,
    "mobile": mobile,
    "national": national,
    "city": city,
    "address": address,
    "postcode": postcode,
    "email": email,
    "enroll_sn": enrollSn,
    "aadhaar_no": aadhaarNo,
    "religion": religion,
    "enable_att": enableAtt,
    "enable_overtime": enableOvertime,
    "enable_holiday": enableHoliday,
    "dev_privilege": devPrivilege,
    "self_password": selfPassword,
    "flow_role": flowRole == null
        ? []
        : List<dynamic>.from(flowRole!.map((x) => x)),
    "status": status,
    "app_status": appStatus,
    "app_role": appRole,
    "update_time": updateTime,
    "fingerprint": fingerprint,
    "face": face,
    "vl_face": vlFace,
    "palm": palm,
  };
}

class Area {
  final int? id;
  final String? areaCode;
  final String? areaName;

  Area({this.id, this.areaCode, this.areaName});

  factory Area.fromJson(Map<String, dynamic> json) => Area(
    id: json["id"],
    areaCode: json["area_code"],
    areaName: json["area_name"],
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "area_code": areaCode,
    "area_name": areaName,
  };
}

class Department {
  final int? id;
  final String? deptCode;
  final String? deptName;

  Department({this.id, this.deptCode, this.deptName});

  factory Department.fromJson(Map<String, dynamic> json) => Department(
    id: json["id"],
    deptCode: json["dept_code"],
    deptName: json["dept_name"],
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "dept_code": deptCode,
    "dept_name": deptName,
  };
}

class Position {
  final int? id;
  final String? positionCode;
  final String? positionName;

  Position({this.id, this.positionCode, this.positionName});

  factory Position.fromJson(Map<String, dynamic> json) => Position(
    id: json["id"],
    positionCode: json["position_code"],
    positionName: json["position_name"],
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "position_code": positionCode,
    "position_name": positionName,
  };
}
