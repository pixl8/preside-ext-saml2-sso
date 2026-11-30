component extends="testbox.system.BaseSpec" {

	function run() {
		describe( "validateSignatures()", function(){
			it( "should return false when no IdP metadata is provided", function(){
				var utils = _getMockedUtils();

				expect( utils.validateSignatures(
					  samlResponse = "<saml/>"
					, idpMeta      = ""
				) ).toBeFalse();
			} );

			it( "should return false when the response and assertions have no signatures", function(){
				var utils = _getMockedUtils();
				utils.$( "xmlToOpenSamlObject", _getResponseStub( responseSigned=false, assertionSigned=false ) );

				expect( utils.validateSignatures(
					  samlResponse = "<saml/>"
					, idpMeta      = "<EntityDescriptor/>"
				) ).toBeFalse();
			} );

			it( "should return true when all present signatures validate", function(){
				var utils = _getMockedUtils();
				utils.$( "xmlToOpenSamlObject", _getResponseStub( responseSigned=true, assertionSigned=true ) );
				utils.$( "validateSignature", true );

				expect( utils.validateSignatures(
					  samlResponse = "<saml/>"
					, idpMeta      = "<EntityDescriptor/>"
				) ).toBeTrue();
			} );

			it( "should return false when any present signature fails validation", function(){
				var utils = _getMockedUtils();
				utils.$( "xmlToOpenSamlObject", _getResponseStub( responseSigned=true, assertionSigned=true ) );
				utils.$( "validateSignature" ).$results( true, false );

				expect( utils.validateSignatures(
					  samlResponse = "<saml/>"
					, idpMeta      = "<EntityDescriptor/>"
				) ).toBeFalse();
			} );

			it( "should return false when an unsigned assertion is present and the response is not signed", function(){
				var utils = _getMockedUtils();
				utils.$( "xmlToOpenSamlObject", _getResponseStub(
					  responseSigned         = false
					, assertionSigned        = true
					, extraUnsignedAssertion = true
				) );

				expect( utils.validateSignatures(
					  samlResponse = "<saml/>"
					, idpMeta      = "<EntityDescriptor/>"
				) ).toBeFalse();
			} );

			it( "should allow an unsigned assertion when the response itself is signed and valid", function(){
				var utils = _getMockedUtils();
				utils.$( "xmlToOpenSamlObject", _getResponseStub(
					  responseSigned         = true
					, assertionSigned        = false
					, extraUnsignedAssertion = false
				) );
				utils.$( "validateSignature", true );

				expect( utils.validateSignatures(
					  samlResponse = "<saml/>"
					, idpMeta      = "<EntityDescriptor/>"
				) ).toBeTrue();
			} );
		} );
	}

// PRIVATE HELPERS
	private any function _getMockedUtils() {
		var utils = getMockBox().createMock( object=new samlIdProvider.OpenSamlUtils() );
		utils.$( "_getCredentialFromMetadata", { mocked=true } );

		return utils;
	}

	private any function _getResponseStub(
		  boolean responseSigned         = false
		, boolean assertionSigned        = false
		, boolean extraUnsignedAssertion = false
	) {
		var assertions = [];
		var assertion  = getMockBox().createStub();

		if ( arguments.assertionSigned ) {
			assertion.$( "getSignature", { signature=true } );
		} else {
			assertion.$( "getSignature" ).$results( JavaCast( "null", 0 ) );
		}
		assertions.append( assertion );

		if ( arguments.extraUnsignedAssertion ) {
			var unsignedAssertion = getMockBox().createStub();
			unsignedAssertion.$( "getSignature" ).$results( JavaCast( "null", 0 ) );
			assertions.prepend( unsignedAssertion );
		}

		var responseObj = getMockBox().createStub();
		if ( arguments.responseSigned ) {
			responseObj.$( "getSignature", { signature=true } );
		} else {
			responseObj.$( "getSignature" ).$results( JavaCast( "null", 0 ) );
		}
		responseObj.$( "getAssertions", assertions );

		return responseObj;
	}

}
