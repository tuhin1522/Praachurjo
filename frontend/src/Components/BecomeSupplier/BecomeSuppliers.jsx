import React, { useState } from "react";
import { NavLink, useNavigate } from "react-router-dom";
import { ToastContainer, toast } from "react-toastify";
import "react-toastify/dist/ReactToastify.css";

const BecomeSuppliers = () => {
  const navigate = useNavigate();
  
  // User table fields
  const [fullName, setFullName] = useState("");
  const [phone, setPhone] = useState("");
  const [email, setEmail] = useState("");
  const [location, setLocation] = useState("");
  const [password, setPassword] = useState("");
  const [confirmPassword, setConfirmPassword] = useState("");
  
  // Supplier table fields
  const [contactPerson, setContactPerson] = useState("");
  const [tradeLicense, setTradeLicense] = useState("");
  const [category, setCategory] = useState("");
  const [productCategory, setProductCategory] = useState("");
  const [ageYears, setAgeYears] = useState("");
  const [image, setImage] = useState("");
  
  // Document uploads (for future implementation)
  const [idDocument, setIdDocument] = useState(null);
  const [licenseDocument, setLicenseDocument] = useState(null);
  const [bankDocument, setBankDocument] = useState(null);
  
  const [termsAccepted, setTermsAccepted] = useState(false);
  const [isLoading, setIsLoading] = useState(false);

  const handleSubmit = async (e) => {
    e.preventDefault();
    
    // Validation
    if (!fullName || !email || !phone || !password || !contactPerson || !tradeLicense) {
      toast.error("Please fill in all required fields", { position: "top-center" });
      return;
    }

    if (password !== confirmPassword) {
      toast.error("Passwords do not match", { position: "top-center" });
      return;
    }

    if (!termsAccepted) {
      toast.error("Please accept the terms and conditions", { position: "top-center" });
      return;
    }

    setIsLoading(true);
    
    try {
      const response = await fetch("http://localhost:5000/supplier/signup", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          // User data
          fullName,
          phone,
          email,
          location,
          password,
          // Supplier data
          contactPerson,
          tradeLicense,
          category,
          productCategory,
          ageYears: parseInt(ageYears) || 0,
          image
        })
      });
      
      const data = await response.json();
      
      if (data.error) {
        toast.error(data.error, { position: 'top-center' });
      } else {
        toast.success("Supplier account created successfully! Pending admin approval.", {
          position: 'top-center',
        });
        setTimeout(() => {
          navigate('/login');
        }, 2000);
      }
    } catch (error) {
      toast.error("Connection error. Please try again.", { position: "top-center" });
    } finally {
      setIsLoading(false);
    }
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-purple-700 via-indigo-800 to-blue-900">
      {/* Simple Navbar with Logo Only */}
      <div className="flex items-center h-[80px] px-6 border-b border-white/10">
        <NavLink to={"/"}>
          <img
            className="w-[150px] brightness-0 invert"
            src="https://i.ibb.co.com/q32M64SH/Praachurjo-Logo-removebg-preview.png"
            alt="Praachurjo"
          />
        </NavLink>
      </div>
      <div className="max-w-4xl mx-auto p-8">
        <form onSubmit={handleSubmit}>
          {/* Section 1: User Account Information */}
          <div className="backdrop-blur-xl bg-white/10 border border-white/20 rounded-2xl p-8 mb-6">
            <input type="checkbox" id="section1" className="hidden peer" defaultChecked />
            <label 
              htmlFor="section1" 
              className="flex justify-between items-center cursor-pointer text-white font-bold text-xl mb-4 peer-checked:mb-6"
            >
              <span>1. Create Your Account (User Information)</span>
              <span className="text-2xl">▼</span>
            </label>
            <div className="hidden peer-checked:block">
              <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div>
                  <label className="text-white/80 text-sm mb-2 block">Full Name *</label>
                  <input 
                    type="text" 
                    placeholder="Enter your full name" 
                    value={fullName}
                    onChange={(e) => setFullName(e.target.value)}
                    className="w-full backdrop-blur-sm bg-white/20 border border-white/30 focus:border-pink-400 focus:bg-white/30 focus:outline-none text-white placeholder-purple-200 px-4 py-2 rounded-xl transition-all"
                    required
                  />
                </div>
                <div>
                  <label className="text-white/80 text-sm mb-2 block">Phone Number *</label>
                  <input 
                    type="tel" 
                    placeholder="Enter your phone number" 
                    value={phone}
                    onChange={(e) => setPhone(e.target.value)}
                    pattern="[0-9]*"
                    minLength="11"
                    maxLength="11"
                    className="w-full backdrop-blur-sm bg-white/20 border border-white/30 focus:border-pink-400 focus:bg-white/30 focus:outline-none text-white placeholder-purple-200 px-4 py-2 rounded-xl transition-all"
                    required
                  />
                </div>
                <div>
                  <label className="text-white/80 text-sm mb-2 block">Email Address *</label>
                  <input 
                    type="email" 
                    placeholder="Enter your email" 
                    value={email}
                    onChange={(e) => setEmail(e.target.value)}
                    className="w-full backdrop-blur-sm bg-white/20 border border-white/30 focus:border-pink-400 focus:bg-white/30 focus:outline-none text-white placeholder-purple-200 px-4 py-2 rounded-xl transition-all"
                    required
                  />
                </div>
                <div>
                  <label className="text-white/80 text-sm mb-2 block">Location/Address</label>
                  <input 
                    type="text" 
                    placeholder="Enter your location" 
                    value={location}
                    onChange={(e) => setLocation(e.target.value)}
                    className="w-full backdrop-blur-sm bg-white/20 border border-white/30 focus:border-pink-400 focus:bg-white/30 focus:outline-none text-white placeholder-purple-200 px-4 py-2 rounded-xl transition-all"
                  />
                </div>
                <div>
                  <label className="text-white/80 text-sm mb-2 block">Password *</label>
                  <input 
                    type="password" 
                    placeholder="Create a password" 
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                    className="w-full backdrop-blur-sm bg-white/20 border border-white/30 focus:border-pink-400 focus:bg-white/30 focus:outline-none text-white placeholder-purple-200 px-4 py-2 rounded-xl transition-all"
                    required
                  />
                </div>
                <div>
                  <label className="text-white/80 text-sm mb-2 block">Confirm Password *</label>
                  <input 
                    type="password" 
                    placeholder="Confirm your password" 
                    value={confirmPassword}
                    onChange={(e) => setConfirmPassword(e.target.value)}
                    className="w-full backdrop-blur-sm bg-white/20 border border-white/30 focus:border-pink-400 focus:bg-white/30 focus:outline-none text-white placeholder-purple-200 px-4 py-2 rounded-xl transition-all"
                    required
                  />
                </div>
              </div>
            </div>
          </div>

          {/* Section 2: Supplier Business Information */}
          <div className="backdrop-blur-xl bg-white/10 border border-white/20 rounded-2xl p-8 mb-6">
            <input type="checkbox" id="section2" className="hidden peer" defaultChecked />
            <label 
              htmlFor="section2" 
              className="flex justify-between items-center cursor-pointer text-white font-bold text-xl mb-4 peer-checked:mb-6"
            >
              <span>2. Supplier Business Information</span>
              <span className="text-2xl">▼</span>
            </label>
            <div className="hidden peer-checked:block">
              <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div>
                  <label className="text-white/80 text-sm mb-2 block">Contact Person Name *</label>
                  <input 
                    type="text" 
                    placeholder="Enter contact person name" 
                    value={contactPerson}
                    onChange={(e) => setContactPerson(e.target.value)}
                    className="w-full backdrop-blur-sm bg-white/20 border border-white/30 focus:border-pink-400 focus:bg-white/30 focus:outline-none text-white placeholder-purple-200 px-4 py-2 rounded-xl transition-all"
                    required
                  />
                </div>
                <div>
                  <label className="text-white/80 text-sm mb-2 block">Trade License Number *</label>
                  <input 
                    type="text" 
                    placeholder="Enter trade license number" 
                    value={tradeLicense}
                    onChange={(e) => setTradeLicense(e.target.value)}
                    className="w-full backdrop-blur-sm bg-white/20 border border-white/30 focus:border-pink-400 focus:bg-white/30 focus:outline-none text-white placeholder-purple-200 px-4 py-2 rounded-xl transition-all"
                    required
                  />
                </div>
                <div>
                  <label className="text-white/80 text-sm mb-2 block">Business Category</label>
                  <select
                    value={category}
                    onChange={(e) => setCategory(e.target.value)}
                    className="w-full backdrop-blur-sm bg-white/20 border border-white/30 focus:border-pink-400 focus:bg-white/30 focus:outline-none text-white px-4 py-2 rounded-xl transition-all"
                  >
                    <option value="" className="bg-purple-900">Select category</option>
                    <option value="Wholesale" className="bg-purple-900">Wholesale</option>
                    <option value="Manufacturing" className="bg-purple-900">Manufacturing</option>
                    <option value="Distribution" className="bg-purple-900">Distribution</option>
                    <option value="Import/Export" className="bg-purple-900">Import/Export</option>
                    <option value="Raw Materials" className="bg-purple-900">Raw Materials</option>
                    <option value="Other" className="bg-purple-900">Other</option>
                  </select>
                </div>
                <div>
                  <label className="text-white/80 text-sm mb-2 block">Product Category Supplied</label>
                  <input 
                    type="text" 
                    placeholder="e.g., Electronics, Textiles, etc." 
                    value={productCategory}
                    onChange={(e) => setProductCategory(e.target.value)}
                    className="w-full backdrop-blur-sm bg-white/20 border border-white/30 focus:border-pink-400 focus:bg-white/30 focus:outline-none text-white placeholder-purple-200 px-4 py-2 rounded-xl transition-all"
                  />
                </div>
                <div>
                  <label className="text-white/80 text-sm mb-2 block">Business Age (Years)</label>
                  <input 
                    type="number" 
                    placeholder="How many years in business?" 
                    value={ageYears}
                    onChange={(e) => setAgeYears(e.target.value)}
                    min="0"
                    className="w-full backdrop-blur-sm bg-white/20 border border-white/30 focus:border-pink-400 focus:bg-white/30 focus:outline-none text-white placeholder-purple-200 px-4 py-2 rounded-xl transition-all"
                  />
                </div>
                <div>
                  <label className="text-white/80 text-sm mb-2 block">Company Image URL</label>
                  <input 
                    type="text" 
                    placeholder="Enter image URL (optional)" 
                    value={image}
                    onChange={(e) => setImage(e.target.value)}
                    className="w-full backdrop-blur-sm bg-white/20 border border-white/30 focus:border-pink-400 focus:bg-white/30 focus:outline-none text-white placeholder-purple-200 px-4 py-2 rounded-xl transition-all"
                  />
                </div>
              </div>
            </div>
          </div>

          {/* Terms and Submit */}
          <div className="backdrop-blur-xl bg-white/10 border border-white/20 rounded-2xl p-6 mt-6">
            <div className="flex items-start gap-3">
              <input 
                type="checkbox" 
                id="terms" 
                checked={termsAccepted}
                onChange={(e) => setTermsAccepted(e.target.checked)}
                className="mt-1 w-4 h-4 accent-pink-500"
                required
              />
              <label htmlFor="terms" className="text-white/80 text-sm">
                I agree to the Terms and Conditions and confirm that all information provided is accurate and complete. I understand that my application will be reviewed by administrators before approval.
              </label>
            </div>
            <button 
              type="submit"
              disabled={isLoading}
              className="w-full mt-6 px-6 py-3 bg-gradient-to-r from-pink-500 to-purple-500 text-white font-bold rounded-xl hover:from-pink-600 hover:to-purple-600 transition-all disabled:opacity-70 disabled:cursor-not-allowed"
            >
              {isLoading ? (
                <span className="flex items-center justify-center gap-2">
                  <svg className="animate-spin h-5 w-5" viewBox="0 0 24 24">
                    <circle className="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" strokeWidth="4" fill="none"></circle>
                    <path className="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path>
                  </svg>
                  Submitting Application...
                </span>
              ) : (
                "Submit Supplier Application"
              )}
            </button>
          </div>
        </form>
      </div>
      <ToastContainer autoClose={2000} />
    </div>
  );
};

export default BecomeSuppliers;
