const { DataTypes } = require('sequelize');
const { sequelize } = require('../config/database');

const Attendance = sequelize.define('Attendance', {
  id: {
    type: DataTypes.UUID,
    defaultValue: DataTypes.UUIDV4,
    primaryKey: true
  },
  employeeId: {
    type: DataTypes.UUID,
    allowNull: false,
    references: {
      model: 'employees',
      key: 'id'
    }
  },
  date: {
    type: DataTypes.DATEONLY,
    allowNull: false
  },
  checkInTime: {
    type: DataTypes.TIME,
    allowNull: true
  },
  checkOutTime: {
    type: DataTypes.TIME,
    allowNull: true
  },
  totalHours: {
    type: DataTypes.DECIMAL(4, 2),
    allowNull: true
  },
  overtimeHours: {
    type: DataTypes.DECIMAL(4, 2),
    defaultValue: 0.00
  },
  breakHours: {
    type: DataTypes.DECIMAL(4, 2),
    defaultValue: 0.00
  },
  status: {
    type: DataTypes.ENUM('Present', 'Absent', 'Half Day', 'Late', 'Early Exit'),
    defaultValue: 'Present'
  },
  attendanceType: {
    type: DataTypes.ENUM('Biometric', 'Manual', 'Remote'),
    defaultValue: 'Manual'
  },
  location: {
    type: DataTypes.STRING,
    allowNull: true
  },
  // For remote attendance with geo-tagging
  latitude: {
    type: DataTypes.DECIMAL(10, 8),
    allowNull: true
  },
  longitude: {
    type: DataTypes.DECIMAL(11, 8),
    allowNull: true
  },
  // For selfie attendance
  selfieUrl: {
    type: DataTypes.STRING,
    allowNull: true
  },
  notes: {
    type: DataTypes.TEXT,
    allowNull: true
  },
  approvedBy: {
    type: DataTypes.UUID,
    allowNull: true,
    references: {
      model: 'employees',
      key: 'id'
    }
  },
  approvedAt: {
    type: DataTypes.DATE,
    allowNull: true
  }
}, {
  tableName: 'attendance',
  timestamps: true,
  indexes: [
    {
      unique: true,
      fields: ['employeeId', 'date']
    },
    {
      fields: ['date']
    },
    {
      fields: ['status']
    },
    {
      fields: ['attendanceType']
    }
  ]
});

module.exports = Attendance;
