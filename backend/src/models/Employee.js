const { DataTypes } = require('sequelize');
const { sequelize } = require('../config/database');

const Employee = sequelize.define('Employee', {
  id: {
    type: DataTypes.UUID,
    defaultValue: DataTypes.UUIDV4,
    primaryKey: true
  },
  employeeId: {
    type: DataTypes.STRING,
    allowNull: false,
    unique: true,
    validate: {
      notEmpty: true
    }
  },
  // Personal Information
  firstName: {
    type: DataTypes.STRING,
    allowNull: false,
    validate: {
      notEmpty: true,
      len: [2, 50]
    }
  },
  lastName: {
    type: DataTypes.STRING,
    allowNull: false,
    validate: {
      notEmpty: true,
      len: [2, 50]
    }
  },
  email: {
    type: DataTypes.STRING,
    allowNull: false,
    unique: true,
    validate: {
      isEmail: true
    }
  },
  phone: {
    type: DataTypes.STRING,
    allowNull: true,
    validate: {
      len: [10, 15]
    }
  },
  dateOfBirth: {
    type: DataTypes.DATEONLY,
    allowNull: true
  },
  gender: {
    type: DataTypes.ENUM('Male', 'Female', 'Other'),
    allowNull: true
  },
  maritalStatus: {
    type: DataTypes.ENUM('Single', 'Married', 'Divorced', 'Widowed'),
    allowNull: true
  },
  
  // Address Information
  address: {
    type: DataTypes.TEXT,
    allowNull: true
  },
  city: {
    type: DataTypes.STRING,
    allowNull: true
  },
  state: {
    type: DataTypes.STRING,
    allowNull: true
  },
  country: {
    type: DataTypes.STRING,
    allowNull: true
  },
  postalCode: {
    type: DataTypes.STRING,
    allowNull: true
  },
  
  // Employment Information
  department: {
    type: DataTypes.STRING,
    allowNull: false
  },
  designation: {
    type: DataTypes.STRING,
    allowNull: false
  },
  joiningDate: {
    type: DataTypes.DATEONLY,
    allowNull: false
  },
  employmentType: {
    type: DataTypes.ENUM('Full-time', 'Part-time', 'Contract', 'Intern'),
    defaultValue: 'Full-time'
  },
  workLocation: {
    type: DataTypes.STRING,
    allowNull: true
  },
  reportingManagerId: {
    type: DataTypes.UUID,
    allowNull: true,
    references: {
      model: 'employees',
      key: 'id'
    }
  },
  
  // Salary Information
  basicSalary: {
    type: DataTypes.DECIMAL(10, 2),
    allowNull: true
  },
  currency: {
    type: DataTypes.STRING,
    defaultValue: 'USD'
  },
  
  // Bank Details
  bankAccountNumber: {
    type: DataTypes.STRING,
    allowNull: true
  },
  bankName: {
    type: DataTypes.STRING,
    allowNull: true
  },
  bankBranch: {
    type: DataTypes.STRING,
    allowNull: true
  },
  ifscCode: {
    type: DataTypes.STRING,
    allowNull: true
  },
  
  // Status
  status: {
    type: DataTypes.ENUM('Active', 'Inactive', 'Terminated', 'On Leave'),
    defaultValue: 'Active'
  },
  
  // Profile Picture
  profilePicture: {
    type: DataTypes.STRING,
    allowNull: true
  },
  
  // Emergency Contact
  emergencyContactName: {
    type: DataTypes.STRING,
    allowNull: true
  },
  emergencyContactPhone: {
    type: DataTypes.STRING,
    allowNull: true
  },
  emergencyContactRelation: {
    type: DataTypes.STRING,
    allowNull: true
  },
  
  // Documents
  documents: {
    type: DataTypes.JSONB,
    allowNull: true
  }
}, {
  tableName: 'employees',
  timestamps: true,
  indexes: [
    {
      unique: true,
      fields: ['employeeId']
    },
    {
      unique: true,
      fields: ['email']
    },
    {
      fields: ['department']
    },
    {
      fields: ['status']
    }
  ]
});

// Define associations
Employee.belongsTo(Employee, {
  as: 'reportingManager',
  foreignKey: 'reportingManagerId'
});

Employee.hasMany(Employee, {
  as: 'subordinates',
  foreignKey: 'reportingManagerId'
});

module.exports = Employee;
